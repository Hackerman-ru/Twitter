module Db.Schema
  ( -- * User table
    UserT(..)
  , User
  , UserExpr
  , userSchema
  , UserId(..)
    -- * Tweet table
  , TweetT(..)
  , Tweet
  , TweetExpr
  , tweetSchema
  , TweetId(..)
    -- * JWT Blacklist table
  , BlacklistedTokenT(..)
  , BlacklistedToken
  , BlacklistedTokenExpr
  , blacklistedTokenSchema
  ) where

import Data.Int (Int32, Int64)
import Data.Text (Text)
import Data.Time (UTCTime)
import GHC.Generics (Generic)
import Rel8
  ( Column, Rel8able, TableSchema(..), Name, Result, Expr
  , DBType, DBEq, DBOrd
  )
import Data.Aeson (ToJSON(..), FromJSON(..), object, (.=))

-- ============================================================
-- Newtype wrappers for IDs (type safety!)
-- ============================================================

-- | Unique identifier for a user.
-- Using a newtype prevents accidentally passing a TweetId where a UserId is expected.
newtype UserId = UserId { getUserId :: Int32 }
  deriving stock (Eq, Ord, Show, Generic)
  deriving newtype (DBType, DBEq, DBOrd, ToJSON, FromJSON)

-- | Unique identifier for a tweet.
newtype TweetId = TweetId { getTweetId :: Int32 }
  deriving stock (Eq, Ord, Show, Generic)
  deriving newtype (DBType, DBEq, DBOrd, ToJSON, FromJSON)

-- ============================================================
-- User table
-- ============================================================

-- | User table schema.
--
-- The type parameter `f` determines the "context":
--   - `f ~ Result`  → Haskell values (what you get after SELECT)
--   - `f ~ Expr`    → SQL expressions (what you use in WHERE, etc.)
--   - `f ~ Name`    → Column names (used in TableSchema)
--
-- This is the core Rel8 pattern: one type, three interpretations.
data UserT f = UserT
  { userId        :: Column f UserId
  , userName      :: Column f Text
  , userPassword  :: Column f Text       -- ^ bcrypt hash
  , userBio       :: Column f (Maybe Text)
  , userIsAdmin   :: Column f Bool
  , userIsBanned  :: Column f Bool
  , userCreatedAt :: Column f UTCTime
  } deriving stock (Generic)
    deriving anyclass (Rel8able)

-- | A User with concrete Haskell values (after SELECT).
type User = UserT Result

-- | A User as SQL expressions (for building queries).
type UserExpr = UserT Expr

-- | Mapping between Haskell type and database table.
-- Column names must match the actual PostgreSQL column names exactly.
userSchema :: TableSchema (UserT Name)
userSchema = TableSchema
  { name    = "users"
  , columns = UserT
      { userId        = "id"
      , userName      = "username"
      , userPassword  = "password_hash"
      , userBio       = "bio"
      , userIsAdmin   = "is_admin"
      , userIsBanned  = "is_banned"
      , userCreatedAt = "created_at"
      }
  }

-- | JSON serialization for User (password hash excluded!)
instance ToJSON User where
  toJSON UserT{..} = object
    [ "id"         .= userId
    , "username"   .= userName
    , "bio"        .= userBio
    , "is_admin"   .= userIsAdmin
    , "is_banned"  .= userIsBanned
    , "created_at" .= userCreatedAt
    ]

-- ============================================================
-- Tweet table
-- ============================================================

-- | Tweet (comment) table schema.
data TweetT f = TweetT
  { tweetId        :: Column f TweetId
  , tweetAuthorId  :: Column f UserId
  , tweetBody      :: Column f Text
  , tweetReplyTo   :: Column f (Maybe TweetId)
  , tweetIsPrivate :: Column f Bool
  , tweetCreatedAt :: Column f UTCTime
  } deriving stock (Generic)
    deriving anyclass (Rel8able)

-- | A Tweet with concrete Haskell values.
type Tweet = TweetT Result

-- | A Tweet as SQL expressions.
type TweetExpr = TweetT Expr

-- | Mapping between Haskell type and database table.
tweetSchema :: TableSchema (TweetT Name)
tweetSchema = TableSchema
  { name    = "tweets"
  , columns = TweetT
      { tweetId        = "id"
      , tweetAuthorId  = "author_id"
      , tweetBody      = "body"
      , tweetReplyTo   = "reply_to"
      , tweetIsPrivate = "is_private"
      , tweetCreatedAt = "created_at"
      }
  }

-- | JSON serialization for Tweet.
instance ToJSON Tweet where
  toJSON TweetT{..} = object
    [ "id"         .= tweetId
    , "author_id"  .= tweetAuthorId
    , "body"       .= tweetBody
    , "reply_to"   .= tweetReplyTo
    , "is_private" .= tweetIsPrivate
    , "created_at" .= tweetCreatedAt
    ]

-- ============================================================
-- JWT Blacklist table
-- ============================================================

-- | JWT blacklist table schema (for logout).
data BlacklistedTokenT f = BlacklistedTokenT
  { btId        :: Column f Int32
  , btToken     :: Column f Text
  , btExpiresAt :: Column f UTCTime
  } deriving stock (Generic)
    deriving anyclass (Rel8able)

-- | A BlacklistedToken with concrete Haskell values.
type BlacklistedToken = BlacklistedTokenT Result

-- | A BlacklistedToken as SQL expressions.
type BlacklistedTokenExpr = BlacklistedTokenT Expr

-- | Mapping between Haskell type and database table.
blacklistedTokenSchema :: TableSchema (BlacklistedTokenT Name)
blacklistedTokenSchema = TableSchema
  { name    = "jwt_blacklist"
  , columns = BlacklistedTokenT
      { btId        = "id"
      , btToken     = "token"
      , btExpiresAt = "expires_at"
      }
  }
