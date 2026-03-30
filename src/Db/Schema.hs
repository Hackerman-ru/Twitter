module Db.Schema (UserId (..), TweetId (..), UserT (..), User, UserExpr, userSchema) where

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
    isBanned :: Column f Bool,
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
            isBanned = "is_banned",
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
        "is_banned" .= isBanned,
        "created_at" .= createdAt
      ]
