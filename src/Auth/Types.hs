{-# OPTIONS_GHC -Wno-orphans #-}

module Auth.Types
  ( AuthenticatedUser(..)
  , AppEnv(..)
  , type AuthProtected
  ) where

import Config (AppConfig(..))
import Db.Schema (UserId)
import Data.Text (Text)
import qualified Database.PostgreSQL.Simple as PG
import qualified Hasql.Connection as Hasql
import Servant (AuthProtect)
import Servant.Server.Experimental.Auth (AuthServerData)

-- | Represents a user extracted from a valid JWT token.
-- This is the "current user" available in all authenticated handlers.
data AuthenticatedUser = AuthenticatedUser
  { authUserId   :: UserId
  , authUserName :: Text
  , authIsAdmin  :: Bool
  } deriving stock (Eq, Show)

-- | Application environment: shared resources available to all handlers.
data AppEnv = AppEnv
  { envConfig       :: AppConfig
  , envPgConnection :: PG.Connection      -- ^ postgresql-simple connection (for migrations/raw SQL)
  , envConnection   :: Hasql.Connection    -- ^ Hasql connection (for Rel8 queries)
  }

-- | Type alias for protected endpoints.
-- Usage in API types:  AuthProtected :> "api" :> "tweets" :> Get '[JSON] [Tweet]
type AuthProtected = AuthProtect "jwt-auth"

-- | Tell Servant what type the "jwt-auth" auth scheme produces.
type instance AuthServerData (AuthProtect "jwt-auth") = AuthenticatedUser
