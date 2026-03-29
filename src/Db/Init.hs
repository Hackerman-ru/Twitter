module Db.Init
  ( initDb
  , connectPg
  , connectHasql
  ) where

import Config (AppConfig(..))
import Database.PostgreSQL.Simple
  ( Connection
  , ConnectInfo(..)
  , connect
  , execute_
  )
import qualified Hasql.Connection as Hasql
import qualified Hasql.Connection.Setting as Hasql.Setting
import qualified Hasql.Connection.Setting.Connection as Hasql.Conn
import qualified Hasql.Connection.Setting.Connection.Param as Hasql.Param
import qualified Data.ByteString.Char8 as BS
import qualified Data.Text.Encoding as TE

-- | Connect to PostgreSQL using postgresql-simple (for migrations/raw SQL).
connectPg :: AppConfig -> IO Connection
connectPg AppConfig{..} = connect ConnectInfo
  { connectHost     = BS.unpack configDbHost
  , connectPort     = fromIntegral configDbPort
  , connectUser     = BS.unpack configDbUser
  , connectPassword = BS.unpack configDbPassword
  , connectDatabase = BS.unpack configDbName
  }

-- | Connect to PostgreSQL using Hasql (for Rel8 queries).
-- Uses Hasql.Connection.Setting API with type-safe constructors (hasql-1.9.3.1).
connectHasql :: AppConfig -> IO Hasql.Connection
connectHasql AppConfig{..} = do
  let connSetting = Hasql.Setting.connection $ Hasql.Conn.params
        [ Hasql.Param.host (TE.decodeUtf8 configDbHost)
        , Hasql.Param.port (fromIntegral configDbPort)
        , Hasql.Param.user (TE.decodeUtf8 configDbUser)
        , Hasql.Param.password (TE.decodeUtf8 configDbPassword)
        , Hasql.Param.dbname (TE.decodeUtf8 configDbName)
        ]
  result <- Hasql.acquire [connSetting]
  case result of
    Left err -> error $ "[DB] Hasql connection failed: " ++ show err
    Right conn -> pure conn

-- | Create all tables if they don't exist.
-- Called once at application startup.
-- Uses postgresql-simple for DDL (Rel8 doesn't support CREATE TABLE).
initDb :: Connection -> IO ()
initDb conn = do
  -- Users table
  _ <- execute_ conn
    " CREATE TABLE IF NOT EXISTS users (                          \
    \   id            SERIAL PRIMARY KEY,                         \
    \   username      TEXT    NOT NULL UNIQUE,                     \
    \   password_hash TEXT    NOT NULL,                            \
    \   bio           TEXT,                                        \
    \   is_admin      BOOLEAN NOT NULL DEFAULT FALSE,             \
    \   is_banned     BOOLEAN NOT NULL DEFAULT FALSE,             \
    \   created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()          \
    \ )                                                           "

  -- Tweets table
  _ <- execute_ conn
    " CREATE TABLE IF NOT EXISTS tweets (                         \
    \   id         SERIAL PRIMARY KEY,                            \
    \   author_id  INT     NOT NULL REFERENCES users(id),         \
    \   body       TEXT    NOT NULL,                               \
    \   reply_to   INT     REFERENCES tweets(id) ON DELETE SET NULL, \
    \   is_private BOOLEAN NOT NULL DEFAULT FALSE,                \
    \   created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),            \
    \   CONSTRAINT private_not_reply                              \
    \     CHECK (NOT is_private OR reply_to IS NULL)              \
    \ )                                                           "

  -- Index for faster lookups by author
  _ <- execute_ conn
    " CREATE INDEX IF NOT EXISTS idx_tweets_author_id             \
    \   ON tweets(author_id)                                      "

  -- Index for faster lookups by reply_to (thread loading)
  _ <- execute_ conn
    " CREATE INDEX IF NOT EXISTS idx_tweets_reply_to              \
    \   ON tweets(reply_to)                                       "

  -- JWT blacklist table (for logout)
  _ <- execute_ conn
    " CREATE TABLE IF NOT EXISTS jwt_blacklist (                  \
    \   id         SERIAL PRIMARY KEY,                            \
    \   token      TEXT        NOT NULL,                           \
    \   expires_at TIMESTAMPTZ NOT NULL                           \
    \ )                                                           "

  -- Index for fast token lookup
  _ <- execute_ conn
    " CREATE INDEX IF NOT EXISTS idx_jwt_blacklist_token          \
    \   ON jwt_blacklist(token)                                   "

  putStrLn "[DB] All tables initialized successfully."
