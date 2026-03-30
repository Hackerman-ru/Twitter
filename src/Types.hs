module Types where

import Config (AppConfig)
import qualified Hasql.Connection as Connection

data AppEnv = AppEnv
  { envConfig :: AppConfig,
    envConnection :: Connection.Connection
  }
