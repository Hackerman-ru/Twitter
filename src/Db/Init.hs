module Db.Init
  ( getConnection,
    initDb,
  )
where

import Config (AppConfig (..))
import qualified Data.ByteString as ByteString
import qualified Hasql.Connection as Connection
import qualified Hasql.Connection.Setting as Setting
import qualified Hasql.Connection.Setting.Connection as SettingConnection
import qualified Hasql.Connection.Setting.Connection.Param as Param
import qualified Hasql.Decoders as Decoders
import qualified Hasql.Encoders as Encoders
import qualified Hasql.Session as Session
import qualified Hasql.Statement as Statement

getConnection :: AppConfig -> IO (Either Connection.ConnectionError Connection.Connection)
getConnection config = Connection.acquire connectionSettings
  where
    connectionSettings = [Setting.connection $ SettingConnection.params params]
    params =
      [ Param.host $ configDbHost config,
        Param.port (fromIntegral $ configDbPort config),
        Param.user $ configDbUser config,
        Param.password $ configDbPassword config,
        Param.dbname $ configDbName config
      ]

initDb :: Connection.Connection -> IO ()
initDb conn = do
  result <- Session.run initDbSession conn
  case result of
    Left err -> error $ "[DB] Initialization failed: " ++ show err
    Right _ -> putStrLn "[DB] All tables initialized successfully."

initDbSession :: Session.Session ()
initDbSession = do
  _ <- Session.statement () createUsersTableStmt
  _ <- Session.statement () createTweetsTableStmt
  _ <- Session.statement () createBannedUsersTableStmt
  _ <- Session.statement () createBannedTagsTableStmt
  return ()

mkStmt :: ByteString.ByteString -> Statement.Statement () ()
mkStmt sql = Statement.Statement sql Encoders.noParams Decoders.noResult False

createUsersTableStmt :: Statement.Statement () ()
createUsersTableStmt = mkStmt createUsersTableSQL

createUsersTableSQL :: ByteString.ByteString
createUsersTableSQL =
  " CREATE TABLE IF NOT EXISTS users (                          \
  \   id            SERIAL PRIMARY KEY,                         \
  \   username      TEXT NOT NULL UNIQUE,                       \
  \   password_hash TEXT NOT NULL,                              \
  \   bio           TEXT,                                       \
  \   is_admin      BOOLEAN NOT NULL DEFAULT FALSE,             \
  \   created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),         \
  \   updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()          \
  \ )                                                           "

createTweetsTableStmt :: Statement.Statement () ()
createTweetsTableStmt = mkStmt createTweetsTableSQL

createTweetsTableSQL :: ByteString.ByteString
createTweetsTableSQL =
  " CREATE TABLE IF NOT EXISTS tweets (                              \
  \   id             SERIAL PRIMARY KEY,                             \
  \   author_id      INTEGER NOT NULL REFERENCES users(id),          \
  \   body           TEXT NOT NULL,                                  \
  \   tags           TEXT[] NOT NULL DEFAULT '{}',                   \
  \   mentions       INTEGER[] NOT NULL DEFAULT '{}',                \
  \   thread_head_id INTEGER REFERENCES tweets(id) ON DELETE SET NULL, \
  \   reply_to       INTEGER REFERENCES tweets(id) ON DELETE SET NULL, \
  \   is_private     BOOLEAN NOT NULL DEFAULT FALSE,                 \
  \   created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),             \
  \   updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()              \
  \ )                                                                "

createBannedUsersTableStmt :: Statement.Statement () ()
createBannedUsersTableStmt = mkStmt createBannedUsersTableSQL

createBannedUsersTableSQL :: ByteString.ByteString
createBannedUsersTableSQL =
  " CREATE TABLE IF NOT EXISTS banned_users (                       \
  \   id         SERIAL PRIMARY KEY,                                \
  \   user_id    INTEGER NOT NULL UNIQUE REFERENCES users(id),      \
  \   created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()                 \
  \ )                                                               "

createBannedTagsTableStmt :: Statement.Statement () ()
createBannedTagsTableStmt = mkStmt createBannedTagsTableSQL

createBannedTagsTableSQL :: ByteString.ByteString
createBannedTagsTableSQL =
  " CREATE TABLE IF NOT EXISTS banned_tags (                        \
  \   id         SERIAL PRIMARY KEY,                                \
  \   tag        TEXT NOT NULL UNIQUE,                               \
  \   created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()                 \
  \ )                                                               "
