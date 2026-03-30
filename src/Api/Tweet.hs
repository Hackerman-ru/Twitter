module Api.Tweet where

import Api.Types (CreateTweetRequest (..), MessageResponse (..), TweetResponse, parseTweet, tweetToResponse)
import qualified Auth.Types as AuthT
import Control.Monad.IO.Class (liftIO)
import Data.ByteString.Lazy (fromStrict)
import Data.Int (Int32)
import Data.Maybe (catMaybes)
import qualified Data.Text as Text
import Data.Text.Encoding (encodeUtf8)
import qualified Db.Ban as Ban
import qualified Db.Schema as Schema
import Db.Tweet (createTweet, deleteTweet, findTweetById, getVisibleThread, getVisibleTweets)
import Db.User (DbError (..), dbErrorToText, findUserById, findUserByUsername)
import Servant
import Types (AppEnv (..))

type TweetAPI =
  "api" :> "tweets" :> AuthT.AuthProtected :> ReqBody '[JSON] CreateTweetRequest :> Post '[JSON] TweetResponse
    :<|> "api" :> "tweets" :> AuthT.AuthProtected :> Capture "id" Int32 :> Delete '[JSON] MessageResponse
    :<|> "api" :> "tweets" :> AuthT.AuthProtected :> Capture "id" Int32 :> Get '[JSON] TweetResponse
    :<|> "api" :> "tweets" :> AuthT.AuthProtected :> Capture "id" Int32 :> "thread" :> Get '[JSON] [TweetResponse]
    :<|> "api" :> "tweets" :> AuthT.AuthProtected :> QueryParam "page" Int32 :> QueryParam "limit" Int32 :> Get '[JSON] [TweetResponse]

tweetHandlers :: AppEnv -> Server TweetAPI
tweetHandlers env =
  createTweetHandler env
    :<|> deleteTweetHandler env
    :<|> getTweetHandler env
    :<|> getThreadHandler env
    :<|> getFeedHandler env

fetchBanLists :: AppEnv -> IO (Either DbError ([Schema.UserId], [Text.Text]))
fetchBanLists env = do
  bannedUsersResult <- Ban.getBannedUserIds (envConnection env)
  bannedTagsResult <- Ban.getBannedTags (envConnection env)
  case (bannedUsersResult, bannedTagsResult) of
    (Right uids, Right tgs) -> pure $ Right (uids, tgs)
    (Left err, _) -> pure $ Left err
    (_, Left err) -> pure $ Left err

dbErr :: DbError -> Handler a
dbErr TweetNotFound = throwError $ err404 {errBody = "Tweet not found"}
dbErr NotAuthorized = throwError $ err403 {errBody = "Not authorized"}
dbErr e = throwError $ err500 {errBody = fromStrict $ encodeUtf8 $ dbErrorToText e}

toResp :: AppEnv -> Schema.Tweet -> Handler TweetResponse
toResp env = liftIO . tweetToResponse (envConnection env)

toResps :: AppEnv -> [Schema.Tweet] -> Handler [TweetResponse]
toResps env = liftIO . mapM (tweetToResponse (envConnection env))

createTweetHandler :: AppEnv -> AuthT.AuthenticatedUser -> CreateTweetRequest -> Handler TweetResponse
createTweetHandler env authUser req = do
  let (cleanBody, foundTags, mentionNames) = parseTweet (body req)
      uid = Schema.UserId (AuthT.userId authUser)
      mReplyTo = Schema.TweetId <$> replyTo req
  mentionIds <- liftIO $ fmap catMaybes $ mapM (resolveMention env) mentionNames
  result <- liftIO $ createTweet (envConnection env) uid cleanBody foundTags mentionIds mReplyTo (isPrivate req)
  case result of
    Left err -> dbErr err
    Right tweet -> toResp env tweet

resolveMention :: AppEnv -> Text.Text -> IO (Maybe Schema.UserId)
resolveMention env uname = do
  result <- findUserByUsername (envConnection env) uname
  case result of
    Right user -> pure $ Just $ Schema.userId user
    Left _ -> pure Nothing

deleteTweetHandler :: AppEnv -> AuthT.AuthenticatedUser -> Int32 -> Handler MessageResponse
deleteTweetHandler env authUser tid = do
  let uid = Schema.UserId (AuthT.userId authUser)
  userResult <- liftIO $ findUserById (envConnection env) uid
  let isAdm = case userResult of
        Right user -> Schema.isAdmin user
        Left _ -> False
  result <- liftIO $ deleteTweet (envConnection env) (Schema.TweetId tid) uid isAdm
  either dbErr (const $ pure $ MessageResponse "Tweet deleted") result

getTweetHandler :: AppEnv -> AuthT.AuthenticatedUser -> Int32 -> Handler TweetResponse
getTweetHandler env authUser tid = do
  let uid = Schema.UserId (AuthT.userId authUser)
  banResult <- liftIO $ fetchBanLists env
  case banResult of
    Left err -> dbErr err
    Right (bannedUids, bannedTgs) -> do
      result <- liftIO $ findTweetById (envConnection env) (Schema.TweetId tid)
      case result of
        Left err -> dbErr err
        Right tweet ->
          if not (isVisible uid bannedUids bannedTgs tweet)
            then throwError $ err404 {errBody = "Tweet not found"}
            else toResp env tweet

isVisible :: Schema.UserId -> [Schema.UserId] -> [Text.Text] -> Schema.Tweet -> Bool
isVisible viewerId bannedUids bannedTgs (Schema.TweetT {..}) =
  not (authorId `elem` bannedUids)
    && not (any (`elem` bannedUids) mentions)
    && not (any (`elem` bannedTgs) tags)
    && (not isPrivate || authorId == viewerId)

getThreadHandler :: AppEnv -> AuthT.AuthenticatedUser -> Int32 -> Handler [TweetResponse]
getThreadHandler env authUser tid = do
  let uid = Schema.UserId (AuthT.userId authUser)
  banResult <- liftIO $ fetchBanLists env
  case banResult of
    Left err -> dbErr err
    Right (bannedUids, bannedTgs) -> do
      result <- liftIO $ getVisibleThread (envConnection env) uid bannedUids bannedTgs (Schema.TweetId tid)
      case result of
        Left err -> dbErr err
        Right tweets -> toResps env tweets

getFeedHandler :: AppEnv -> AuthT.AuthenticatedUser -> Maybe Int32 -> Maybe Int32 -> Handler [TweetResponse]
getFeedHandler env authUser mPage mLimit = do
  let uid = Schema.UserId (AuthT.userId authUser)
      pg = maybe 1 Prelude.id mPage
      lim = maybe 20 Prelude.id mLimit
  banResult <- liftIO $ fetchBanLists env
  case banResult of
    Left err -> dbErr err
    Right (bannedUids, bannedTgs) -> do
      result <- liftIO $ getVisibleTweets (envConnection env) uid bannedUids bannedTgs pg lim
      case result of
        Left err -> dbErr err
        Right tweets -> toResps env tweets
