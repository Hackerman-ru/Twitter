{-# OPTIONS_GHC -Wno-deriving-defaults #-}

module Api.Types
  ( RegisterRequest (..),
    LoginRequest (..),
    AuthResponse (..),
    MessageResponse (..),
    UsernameResponse (..),
    CreateTweetRequest (..),
    BanUserRequest (..),
    BanTagRequest (..),
    TweetResponse (..),
    tweetToResponse,
    parseTweet,
  )
where

import Data.Aeson (FromJSON, ToJSON)
import Data.Int (Int32)
import Data.List (nub)
import Data.Maybe (mapMaybe)
import qualified Data.Swagger as Swagger
import qualified Data.Text as Text
import Data.Time (UTCTime)
import qualified Db.Schema as Schema
import Db.User (findUserById)
import GHC.Generics (Generic)
import qualified Hasql.Connection as Connection

data RegisterRequest = RegisterRequest
  { username :: Text.Text,
    password :: Text.Text,
    bio :: Maybe Text.Text
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

data LoginRequest = LoginRequest
  { username :: Text.Text,
    password :: Text.Text
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

newtype AuthResponse = AuthResponse
  { authToken :: Text.Text
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

newtype MessageResponse = MessageResponse
  { message :: Text.Text
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

newtype UsernameResponse = UsernameResponse
  { username :: Text.Text
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

data CreateTweetRequest = CreateTweetRequest
  { body :: Text.Text,
    replyTo :: Maybe Int32,
    isPrivate :: Bool
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

newtype BanUserRequest = BanUserRequest
  { userId :: Int32
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

newtype BanTagRequest = BanTagRequest
  { tag :: Text.Text
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

data TweetResponse = TweetResponse
  { tweetId :: Int32,
    author :: Text.Text,
    body :: Text.Text,
    tags :: [Text.Text],
    mentions :: [Text.Text],
    isPrivate :: Bool,
    createdAt :: UTCTime
  }
  deriving (Show, Eq, Generic, FromJSON, ToJSON, Swagger.ToSchema)

resolveUsername :: Connection.Connection -> Schema.UserId -> IO Text.Text
resolveUsername conn uid = do
  result <- findUserById conn uid
  case result of
    Right user -> pure $ Schema.username user
    Left _ -> pure $ Text.pack $ "user#" ++ show (Schema.getUserId uid)

tweetToResponse :: Connection.Connection -> Schema.Tweet -> IO TweetResponse
tweetToResponse conn (Schema.TweetT {..}) = do
  authorName <- resolveUsername conn authorId
  mentionNames <- mapM (resolveUsername conn) mentions
  pure
    TweetResponse
      { tweetId = Schema.getTweetId tweetId,
        author = authorName,
        Api.Types.body = body,
        Api.Types.tags = tags,
        Api.Types.mentions = mentionNames,
        Api.Types.isPrivate = isPrivate,
        Api.Types.createdAt = createdAt
      }

parseTweet :: Text.Text -> (Text.Text, [Text.Text], [Text.Text])
parseTweet txt = (cleanBody, nub foundTags, nub foundMentions)
  where
    ws = Text.words txt
    foundTags = mapMaybe toTag ws
    foundMentions = mapMaybe toMention ws
    cleanWords = filter (\w -> not (isTag' w) && not (isMention' w)) ws
    cleanBody = Text.unwords cleanWords
    toTag w = if isTag' w then Just (Text.tail w) else Nothing
    toMention w = if isMention' w then Just (Text.tail w) else Nothing
    isTag' w = Text.isPrefixOf "#" w && Text.length w > 1
    isMention' w = Text.isPrefixOf "@" w && Text.length w > 1
