{-# OPTIONS_GHC -Wno-orphans #-}

module Auth.Types (AuthenticatedUser (..), AuthProtected) where

import Data.Aeson (FromJSON, ToJSON)
import Data.Int (Int32)
import qualified Data.Text as Text
import GHC.Generics (Generic)
import Servant.API (AuthProtect)
import qualified Servant.Auth.JWT as JWT
import Servant.Server.Experimental.Auth (AuthServerData)

data AuthenticatedUser = AuthenticatedUser
  { userId :: Int32,
    username :: Text.Text,
    isAdmin :: Bool
  }
  deriving (Eq, Show, Generic, FromJSON, ToJSON, JWT.ToJWT, JWT.FromJWT)

type AuthProtected = AuthProtect "jwt-auth"

type instance AuthServerData AuthProtected = AuthenticatedUser
