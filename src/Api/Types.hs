{-# OPTIONS_GHC -Wno-deriving-defaults #-}

module Api.Types (RegisterRequest (..), LoginRequest (..), AuthResponse (..), MessageResponse (..), UsernameResponse (..)) where

import Data.Aeson (FromJSON, ToJSON)
import qualified Data.Swagger as Swagger
import qualified Data.Text as Text
import GHC.Generics (Generic)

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
