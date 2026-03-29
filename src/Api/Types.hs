module Api.Types
  ( -- * Auth requests/responses
    RegisterRequest(..)
  , LoginRequest(..)
  , AuthResponse(..)
  , MessageResponse(..)
    -- * Tweet requests/responses
  , CreateTweetRequest(..)
  , TweetResponse(..)
  , TweetWithRepliesResponse(..)
  , PaginatedTweetsResponse(..)
    -- * Pagination
  , Pagination(..)
  , defaultPagination
  ) where

import Data.Aeson
  ( FromJSON(..), ToJSON(..)
  , object, withObject
  , (.:), (.:?), (.=)
  )
import Data.Swagger
  ( ToSchema(..)
  , SchemaOptions(..), fieldLabelModifier
  , genericDeclareNamedSchema, defaultSchemaOptions
  )
import Data.Text (Text)
import GHC.Generics (Generic)

-- ============================================================
-- Auth DTO
-- ============================================================

-- | Request body for POST /api/register
data RegisterRequest = RegisterRequest
  { registerUsername :: Text
  , registerPassword :: Text
  , registerBio      :: Maybe Text
  } deriving stock (Eq, Show, Generic)

instance FromJSON RegisterRequest where
  parseJSON = withObject "RegisterRequest" $ \v -> RegisterRequest
    <$> v .: "username"
    <*> v .: "password"
    <*> v .:? "bio"

-- | Request body for POST /api/login
data LoginRequest = LoginRequest
  { loginUsername :: Text
  , loginPassword :: Text
  } deriving stock (Eq, Show, Generic)

instance FromJSON LoginRequest where
  parseJSON = withObject "LoginRequest" $ \v -> LoginRequest
    <$> v .: "username"
    <*> v .: "password"

-- | Response for successful login: contains the JWT token.
data AuthResponse = AuthResponse
  { authToken :: Text
  } deriving stock (Eq, Show, Generic)

instance ToJSON AuthResponse where
  toJSON AuthResponse{..} = object [ "token" .= authToken ]

-- | Generic message response (for logout, delete, ban, etc.)
data MessageResponse = MessageResponse
  { message :: Text
  } deriving stock (Eq, Show, Generic)

instance ToJSON MessageResponse where
  toJSON MessageResponse{..} = object [ "message" .= message ]

-- ============================================================
-- Tweet DTO
-- ============================================================

-- | Request body for POST /api/tweets
data CreateTweetRequest = CreateTweetRequest
  { createTweetBody      :: Text
  , createTweetReplyTo   :: Maybe Int   -- ^ tweet ID to reply to (optional)
  , createTweetIsPrivate :: Maybe Bool  -- ^ default: False
  } deriving stock (Eq, Show, Generic)

instance FromJSON CreateTweetRequest where
  parseJSON = withObject "CreateTweetRequest" $ \v -> CreateTweetRequest
    <$> v .:  "body"
    <*> v .:? "reply_to"
    <*> v .:? "is_private"

-- | Response for a single tweet.
data TweetResponse = TweetResponse
  { tweetRespId        :: Int
  , tweetRespAuthorId  :: Int
  , tweetRespBody      :: Text
  , tweetRespReplyTo   :: Maybe Int
  , tweetRespIsPrivate :: Bool
  , tweetRespCreatedAt :: Text
  } deriving stock (Eq, Show, Generic)

instance ToJSON TweetResponse where
  toJSON TweetResponse{..} = object
    [ "id"         .= tweetRespId
    , "author_id"  .= tweetRespAuthorId
    , "body"       .= tweetRespBody
    , "reply_to"   .= tweetRespReplyTo
    , "is_private" .= tweetRespIsPrivate
    , "created_at" .= tweetRespCreatedAt
    ]

-- | Response for GET /api/tweets/:id — tweet with paginated replies.
data TweetWithRepliesResponse = TweetWithRepliesResponse
  { twrTweet   :: TweetResponse
  , twrReplies :: [TweetResponse]
  , twrPage    :: Int
  , twrTotal   :: Int
  } deriving stock (Eq, Show, Generic)

instance ToJSON TweetWithRepliesResponse where
  toJSON TweetWithRepliesResponse{..} = object
    [ "tweet"   .= twrTweet
    , "replies" .= twrReplies
    , "page"    .= twrPage
    , "total"   .= twrTotal
    ]

-- | Response for GET /api/tweets — paginated list of tweets.
data PaginatedTweetsResponse = PaginatedTweetsResponse
  { ptrTweets :: [TweetResponse]
  , ptrPage   :: Int
  , ptrTotal  :: Int
  } deriving stock (Eq, Show, Generic)

instance ToJSON PaginatedTweetsResponse where
  toJSON PaginatedTweetsResponse{..} = object
    [ "tweets" .= ptrTweets
    , "page"   .= ptrPage
    , "total"  .= ptrTotal
    ]

-- ============================================================
-- Pagination helper
-- ============================================================

-- | Pagination parameters extracted from query string.
data Pagination = Pagination
  { paginationPage    :: Int  -- ^ 1-based page number
  , paginationPerPage :: Int  -- ^ items per page
  } deriving stock (Eq, Show)

-- | Default pagination: page 1, 20 items per page.
defaultPagination :: Pagination
defaultPagination = Pagination 1 20

-- ============================================================
-- ToSchema instances for Swagger documentation
-- ============================================================

-- | Custom schema options that strip prefixes from field names
-- to generate clean JSON field names in Swagger documentation
customSchemaOptions :: SchemaOptions
customSchemaOptions = defaultSchemaOptions
  { fieldLabelModifier = stripPrefix
  }
  where
    stripPrefix str = case str of
      "registerUsername" -> "username"
      "registerPassword" -> "password"
      "registerBio"      -> "bio"
      "loginUsername"    -> "username"
      "loginPassword"    -> "password"
      "authToken"        -> "token"
      "message"          -> "message"
      "createTweetBody"      -> "body"
      "createTweetReplyTo"   -> "reply_to"
      "createTweetIsPrivate" -> "is_private"
      "tweetRespId"        -> "id"
      "tweetRespAuthorId"  -> "author_id"
      "tweetRespBody"      -> "body"
      "tweetRespReplyTo"   -> "reply_to"
      "tweetRespIsPrivate" -> "is_private"
      "tweetRespCreatedAt" -> "created_at"
      "twrTweet"   -> "tweet"
      "twrReplies" -> "replies"
      "twrPage"    -> "page"
      "twrTotal"   -> "total"
      "ptrTweets" -> "tweets"
      "ptrPage"   -> "page"
      "ptrTotal"  -> "total"
      other       -> other

instance ToSchema RegisterRequest where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema LoginRequest where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema AuthResponse where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema MessageResponse where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema CreateTweetRequest where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema TweetResponse where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema TweetWithRepliesResponse where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions

instance ToSchema PaginatedTweetsResponse where
  declareNamedSchema = genericDeclareNamedSchema customSchemaOptions
