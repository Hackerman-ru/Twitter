module Db.Schema
  ( UserId (..),
    TweetId (..),
    UserT (..),
    User,
    UserExpr,
    userSchema,
    TweetT (..),
    Tweet,
    TweetExpr,
    tweetSchema,
    BannedUserT (..),
    BannedUser,
    BannedUserExpr,
    bannedUserSchema,
    BannedTagT (..),
    BannedTag,
    BannedTagExpr,
    bannedTagSchema,
  )
where

import Data.Aeson (FromJSON, ToJSON (..), object, (.=))
import Data.Int (Int32)
import qualified Data.Text as Text
import Data.Time (UTCTime)
import GHC.Generics (Generic)
import Rel8 (Column, DBEq, DBOrd, DBType, Expr, Name, Rel8able, Result, TableSchema (..))

newtype UserId = UserId {getUserId :: Int32}
  deriving stock (Eq, Ord, Show, Generic)
  deriving newtype (DBType, DBEq, DBOrd, ToJSON, FromJSON)

newtype TweetId = TweetId {getTweetId :: Int32}
  deriving stock (Eq, Ord, Show, Generic)
  deriving newtype (DBType, DBEq, DBOrd, ToJSON, FromJSON)

data UserT f = UserT
  { userId :: Column f UserId,
    username :: Column f Text.Text,
    passwordHash :: Column f Text.Text,
    bio :: Column f (Maybe Text.Text),
    isAdmin :: Column f Bool,
    createdAt :: Column f UTCTime,
    updatedAt :: Column f UTCTime
  }
  deriving stock (Generic)
  deriving anyclass (Rel8able)

type User = UserT Result

type UserExpr = UserT Expr

userSchema :: TableSchema (UserT Name)
userSchema =
  TableSchema
    { name = "users",
      columns =
        UserT
          { userId = "id",
            username = "username",
            passwordHash = "password_hash",
            bio = "bio",
            isAdmin = "is_admin",
            createdAt = "created_at",
            updatedAt = "updated_at"
          }
    }

instance ToJSON User where
  toJSON UserT {..} =
    object
      [ "id" .= userId,
        "username" .= username,
        "bio" .= bio,
        "is_admin" .= isAdmin,
        "created_at" .= createdAt
      ]

data TweetT f = TweetT
  { tweetId :: Column f TweetId,
    authorId :: Column f UserId,
    body :: Column f Text.Text,
    tags :: Column f [Text.Text],
    mentions :: Column f [UserId],
    threadHeadId :: Column f (Maybe TweetId),
    replyTo :: Column f (Maybe TweetId),
    isPrivate :: Column f Bool,
    createdAt :: Column f UTCTime,
    updatedAt :: Column f UTCTime
  }
  deriving stock (Generic)
  deriving anyclass (Rel8able)

type Tweet = TweetT Result

type TweetExpr = TweetT Expr

tweetSchema :: TableSchema (TweetT Name)
tweetSchema =
  TableSchema
    { name = "tweets",
      columns =
        TweetT
          { tweetId = "id",
            authorId = "author_id",
            body = "body",
            tags = "tags",
            mentions = "mentions",
            threadHeadId = "thread_head_id",
            replyTo = "reply_to",
            isPrivate = "is_private",
            createdAt = "created_at",
            updatedAt = "updated_at"
          }
    }

instance ToJSON Tweet where
  toJSON TweetT {..} =
    object
      [ "id" .= tweetId,
        "author_id" .= authorId,
        "body" .= body,
        "tags" .= tags,
        "mentions" .= mentions,
        "thread_head_id" .= threadHeadId,
        "reply_to" .= replyTo,
        "is_private" .= isPrivate,
        "created_at" .= createdAt
      ]

data BannedUserT f = BannedUserT
  { bannedUserId :: Column f Int32,
    bannedUserUserId :: Column f UserId,
    bannedUserCreatedAt :: Column f UTCTime
  }
  deriving stock (Generic)
  deriving anyclass (Rel8able)

type BannedUser = BannedUserT Result

type BannedUserExpr = BannedUserT Expr

bannedUserSchema :: TableSchema (BannedUserT Name)
bannedUserSchema =
  TableSchema
    { name = "banned_users",
      columns =
        BannedUserT
          { bannedUserId = "id",
            bannedUserUserId = "user_id",
            bannedUserCreatedAt = "created_at"
          }
    }

data BannedTagT f = BannedTagT
  { bannedTagId :: Column f Int32,
    bannedTagTag :: Column f Text.Text,
    bannedTagCreatedAt :: Column f UTCTime
  }
  deriving stock (Generic)
  deriving anyclass (Rel8able)

type BannedTag = BannedTagT Result

type BannedTagExpr = BannedTagT Expr

bannedTagSchema :: TableSchema (BannedTagT Name)
bannedTagSchema =
  TableSchema
    { name = "banned_tags",
      columns =
        BannedTagT
          { bannedTagId = "id",
            bannedTagTag = "tag",
            bannedTagCreatedAt = "created_at"
          }
    }
