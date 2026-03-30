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
  _ <- Session.statement () createTwitterTableStmt
  return ()

createUsersTableStmt :: Statement.Statement () ()
createUsersTableStmt =
  Statement.Statement
    createUsersTableSQL
    Encoders.noParams
    Decoders.noResult
    False

createUsersTableSQL :: ByteString.ByteString
createUsersTableSQL =
  " CREATE TABLE IF NOT EXISTS users (                          \
  \   id            SERIAL PRIMARY KEY,                         \
  \   username      TEXT NOT NULL UNIQUE,                       \
  \   password_hash TEXT NOT NULL,                              \
  \   bio           TEXT,                                       \
  \   is_admin      BOOLEAN NOT NULL DEFAULT FALSE,             \
  \   is_banned     BOOLEAN NOT NULL DEFAULT FALSE,             \
  \   created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),         \
  \   updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()          \
  \ )                                                           "

createTwitterTableStmt :: Statement.Statement () ()
createTwitterTableStmt =
  Statement.Statement
    createTweetsTableSQL
    Encoders.noParams
    Decoders.noResult
    False

createTweetsTableSQL :: ByteString.ByteString
createTweetsTableSQL =
  " CREATE TABLE IF NOT EXISTS tweets (                            \
  \   id         SERIAL PRIMARY KEY,                               \
  \   author_id  BIGINT  NOT NULL REFERENCES users(id),            \
  \   body       TEXT    NOT NULL,                                 \
  \   reply_to   BIGINT  REFERENCES tweets(id) ON DELETE SET NULL, \
  \   is_private BOOLEAN NOT NULL DEFAULT FALSE,                   \
  \   created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),               \
  \   updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()                \
  \ )                                                              "
