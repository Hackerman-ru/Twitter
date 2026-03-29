module Config
  ( AppConfig(..)
  , loadConfig
  ) where

import Data.ByteString (ByteString)
import qualified Data.ByteString.Char8 as BS
import System.Environment (lookupEnv)
import Data.Maybe (fromMaybe)

-- | Application configuration, read from environment variables.
data AppConfig = AppConfig
  { configDbHost     :: ByteString   -- ^ PostgreSQL host
  , configDbPort     :: Int          -- ^ PostgreSQL port
  , configDbUser     :: ByteString   -- ^ PostgreSQL user
  , configDbPassword :: ByteString   -- ^ PostgreSQL password
  , configDbName     :: ByteString   -- ^ PostgreSQL database name
  , configJwtSecret  :: ByteString   -- ^ Secret key for JWT signing
  , configPort       :: Int          -- ^ HTTP server port
  , configJwtExpiry  :: Int          -- ^ JWT token expiry in seconds (default: 3600)
  } deriving stock (Show)

-- | Load configuration from environment variables with sensible defaults.
--
-- Environment variables:
--   DB_HOST       (default: "127.0.0.1")
--   DB_PORT       (default: 5432)
--   DB_USER       (default: "postgres")
--   DB_PASSWORD   (default: "postgres")
--   DB_NAME       (default: "twitter")
--   JWT_SECRET    (default: "change-me-in-production")
--   PORT          (default: 8080)
--   JWT_EXPIRY    (default: 3600)
loadConfig :: IO AppConfig
loadConfig = do
  dbHost     <- envOrDefault "DB_HOST"     "127.0.0.1"
  dbPort     <- envOrDefaultInt "DB_PORT"  5432
  dbUser     <- envOrDefault "DB_USER"     "postgres"
  dbPassword <- envOrDefault "DB_PASSWORD" "postgres"
  dbName     <- envOrDefault "DB_NAME"     "twitter"
  jwtSecret  <- envOrDefault "JWT_SECRET"  "change-me-in-production"
  port       <- envOrDefaultInt "PORT"     8080
  jwtExpiry  <- envOrDefaultInt "JWT_EXPIRY" 3600
  pure AppConfig
    { configDbHost     = BS.pack dbHost
    , configDbPort     = dbPort
    , configDbUser     = BS.pack dbUser
    , configDbPassword = BS.pack dbPassword
    , configDbName     = BS.pack dbName
    , configJwtSecret  = BS.pack jwtSecret
    , configPort       = port
    , configJwtExpiry  = jwtExpiry
    }

envOrDefault :: String -> String -> IO String
envOrDefault key def = fromMaybe def <$> lookupEnv key

envOrDefaultInt :: String -> Int -> IO Int
envOrDefaultInt key def = maybe def read <$> lookupEnv key
