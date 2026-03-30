module Db.Tweet
  ( createTweet,
    deleteTweet,
    findTweetById,
    getTweetsByThread,
    getTweetsPaginated,
    getVisibleTweets,
    getVisibleThread,
  )
where

import Data.Functor.Contravariant ((>$<))
import Data.Int (Int32)
import qualified Data.List as List
import qualified Data.Text as Text
import Db.Schema (Tweet, TweetExpr, TweetId (..), TweetT (..), UserId (..), tweetSchema)
import Db.User (DbError (..))
import qualified Hasql.Connection as Connection
import qualified Hasql.Session as Session
import Rel8 (Delete (..), Insert (..), OnConflict (Abort), Query, Returning (Returning), asc, delete, desc, each, insert, limit, lit, offset, orderBy, run, select, unsafeDefault, values, where_, (==.), (||.))

createTweet ::
  Connection.Connection ->
  UserId ->
  Text.Text ->
  [Text.Text] ->
  [UserId] ->
  Maybe TweetId ->
  Bool ->
  IO (Either DbError Tweet)
createTweet conn uid txtBody tgs mnts mReplyTo priv = do
  headId <- case mReplyTo of
    Nothing -> pure Nothing
    Just replyId -> do
      parentResult <- Session.run (Session.statement () (run $ select $ findById replyId)) conn
      case parentResult of
        Right [parent] -> pure $ Just $ maybe replyId Prelude.id (threadHeadId parent)
        _ -> pure $ Just replyId
  result <-
    Session.run
      (Session.statement () (run $ insert $ ins headId))
      conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to create tweet: " <> Text.pack (show err)
    Right [tweet] -> pure $ Right tweet
    Right [] -> pure $ Left $ UnexpectedResult "Tweet creation returned no results"
    Right _ -> pure $ Left $ UnexpectedResult "Tweet creation returned multiple results"
  where
    ins headId =
      Insert
        tweetSchema
        ( values
            [ TweetT
                unsafeDefault
                (lit uid)
                (lit txtBody)
                (lit tgs)
                (lit mnts)
                (lit headId)
                (lit mReplyTo)
                (lit priv)
                unsafeDefault
                unsafeDefault
            ]
        )
        Abort
        (Returning Prelude.id)

deleteTweet :: Connection.Connection -> TweetId -> UserId -> Bool -> IO (Either DbError ())
deleteTweet conn tid uid isAdm = do
  tweetResult <- Session.run (Session.statement () (run $ select $ findById tid)) conn
  case tweetResult of
    Left err -> pure $ Left $ DatabaseError $ Text.pack (show err)
    Right [] -> pure $ Left TweetNotFound
    Right (tweet : _) ->
      if authorId tweet /= uid && not isAdm
        then pure $ Left NotAuthorized
        else do
          delResult <- Session.run (Session.statement () (run $ delete del)) conn
          case delResult of
            Left err -> pure $ Left $ DatabaseError $ Text.pack (show err)
            Right _ -> pure $ Right ()
  where
    del :: Delete (Query TweetExpr)
    del =
      Delete
        tweetSchema
        (pure ())
        (\_ row -> tweetId row ==. lit tid)
        (Returning Prelude.id)

findTweetById :: Connection.Connection -> TweetId -> IO (Either DbError Tweet)
findTweetById conn tid = do
  result <- Session.run (Session.statement () (run $ select $ findById tid)) conn
  case result of
    Right [tweet] -> pure $ Right tweet
    Right [] -> pure $ Left TweetNotFound
    Right _ -> pure $ Left $ UnexpectedResult "findTweetById returned multiple results"
    Left err -> pure $ Left $ DatabaseError $ Text.pack (show err)

findById :: TweetId -> Query TweetExpr
findById tid = do
  tweet <- each tweetSchema
  where_ $ tweetId tweet ==. lit tid
  pure tweet

getTweetsByThread :: Connection.Connection -> TweetId -> IO (Either DbError [Tweet])
getTweetsByThread conn headId = do
  result <- Session.run (Session.statement () (run $ select $ threadQuery headId)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ Text.pack (show err)
    Right tweets -> pure $ Right tweets

threadQuery :: TweetId -> Query TweetExpr
threadQuery headId =
  orderBy (createdAt >$< asc) $ do
    tweet <- each tweetSchema
    where_ $ tweetId tweet ==. lit headId ||. threadHeadId tweet ==. lit (Just headId)
    pure tweet

getTweetsPaginated :: Connection.Connection -> Int32 -> Int32 -> IO (Either DbError [Tweet])
getTweetsPaginated conn pg lim = do
  result <- Session.run (Session.statement () (run $ select $ paginatedQuery pg lim)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ Text.pack (show err)
    Right tweets -> pure $ Right tweets

paginatedQuery :: Int32 -> Int32 -> Query TweetExpr
paginatedQuery pg lim =
  limit (fromIntegral lim) $
    offset (fromIntegral $ (pg - 1) * lim) $
      orderBy (createdAt >$< desc) $
        each tweetSchema

isVisible :: UserId -> [UserId] -> [Text.Text] -> Tweet -> Bool
isVisible viewerId bannedUids bannedTgs tweet =
  not (authorId tweet `elem` bannedUids)
    && not (any (`elem` bannedUids) (mentions tweet))
    && not (any (`elem` bannedTgs) (tags tweet))
    && (not (isPrivate tweet) || authorId tweet == viewerId)

getVisibleTweets ::
  Connection.Connection ->
  UserId ->
  [UserId] ->
  [Text.Text] ->
  Int32 ->
  Int32 ->
  IO (Either DbError [Tweet])
getVisibleTweets conn viewerId bannedUids bannedTgs pg lim = do
  let fetchSize = lim * 3
  result <- getTweetsPaginated conn pg fetchSize
  case result of
    Left err -> pure $ Left err
    Right tweets ->
      pure $ Right $ List.take (fromIntegral lim) $ filter (isVisible viewerId bannedUids bannedTgs) tweets

getVisibleThread ::
  Connection.Connection ->
  UserId ->
  [UserId] ->
  [Text.Text] ->
  TweetId ->
  IO (Either DbError [Tweet])
getVisibleThread conn viewerId bannedUids bannedTgs headId = do
  result <- getTweetsByThread conn headId
  case result of
    Left err -> pure $ Left err
    Right tweets ->
      pure $ Right $ filter (isVisible viewerId bannedUids bannedTgs) tweets
