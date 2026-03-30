module Config
  ( AppConfig (..),
    loadConfig,
  )
where

import qualified Data.Text as Text
import System.Environment (lookupEnv)
import System.Environment.Blank (getEnvDefault)

data AppConfig = AppConfig
  { configDbHost :: Text.Text,
    configDbPort :: Int,
    configDbUser :: Text.Text,
    configDbPassword :: Text.Text,
    configDbName :: Text.Text,
    configJwtSecret :: Text.Text,
    configPort :: Int,
    configJwtExpiry :: Int
  }
  deriving stock (Show)

loadConfig :: IO AppConfig
loadConfig = do
  dbHost <- getEnvDefault "DB_HOST" "127.0.0.1"
  dbPort <- getEnvDefaultInt "DB_PORT" 5432
  dbUser <- getEnvDefault "DB_USER" "postgres"
  dbPassword <- getEnvDefault "DB_PASSWORD" "postgres"
  dbName <- getEnvDefault "DB_NAME" "twitter"
  jwtSecret <- getEnvDefault "JWT_SECRET" "some-spicy-juicy-secret-key-32chars-minimum"
  port <- getEnvDefaultInt "PORT" 8080
  jwtExpiry <- getEnvDefaultInt "JWT_EXPIRY" 3600 -- seconds (1 hour)
  pure
    AppConfig
      { configDbHost = Text.pack dbHost,
        configDbPort = dbPort,
        configDbUser = Text.pack dbUser,
        configDbPassword = Text.pack dbPassword,
        configDbName = Text.pack dbName,
        configJwtSecret = Text.pack jwtSecret,
        configPort = port,
        configJwtExpiry = jwtExpiry
      }

getEnvDefaultInt :: String -> Int -> IO Int
getEnvDefaultInt key def = maybe def read <$> lookupEnv key
