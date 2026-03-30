module Db.User
  ( createUser,
    findUserByUsername,
    findUserById,
    DbError (..),
    dbErrorToText,
    isUniqueViolation,
  )
where

import qualified Data.Text as Text
import Db.Schema (User, UserExpr, UserId, UserT (..), userSchema)
import qualified Hasql.Connection as Connection
import qualified Hasql.Session as Session
import Rel8 (Insert (Insert), OnConflict (Abort), Query, Returning (Returning), each, insert, lit, run, select, unsafeDefault, values, where_, (==.))

data DbError
  = UserAlreadyExists Text.Text
  | UserNotFound
  | TweetNotFound
  | NotAuthorized
  | DatabaseError Text.Text
  | UnexpectedResult Text.Text
  deriving (Show, Eq)

dbErrorToText :: DbError -> Text.Text
dbErrorToText (UserAlreadyExists uname) = "User '" <> uname <> "' already exists"
dbErrorToText UserNotFound = "User not found"
dbErrorToText TweetNotFound = "Tweet not found"
dbErrorToText NotAuthorized = "Not authorized"
dbErrorToText (DatabaseError msg) = "Database error: " <> msg
dbErrorToText (UnexpectedResult msg) = "Unexpected result: " <> msg

isUniqueViolation :: Text.Text -> Bool
isUniqueViolation errMsg =
  Text.isInfixOf "unique" (Text.toLower errMsg)
    || Text.isInfixOf "duplicate" (Text.toLower errMsg)
    || Text.isInfixOf "already exists" (Text.toLower errMsg)

createUser :: Connection.Connection -> Text.Text -> Text.Text -> Maybe Text.Text -> IO (Either DbError User)
createUser conn uname hash bio = do
  result <-
    Session.run
      (Session.statement () (run $ insert $ insertUser uname hash bio))
      conn
  case result of
    Left err ->
      let errMsg = Text.pack (show err)
       in if isUniqueViolation errMsg
            then pure $ Left $ UserAlreadyExists uname
            else pure $ Left $ DatabaseError $ "Failed to create user: " <> errMsg
    Right [user] -> pure $ Right user
    Right [] -> pure $ Left $ UnexpectedResult "User creation returned no results"
    Right _ -> pure $ Left $ UnexpectedResult "User creation returned unexpected multiple results"

insertUser :: Text.Text -> Text.Text -> Maybe Text.Text -> Insert (Query UserExpr)
insertUser uname hash bio =
  Insert
    userSchema
    ( values
        [ UserT
            unsafeDefault
            (lit uname)
            (lit hash)
            (lit bio)
            (lit False)
            unsafeDefault
            unsafeDefault
        ]
    )
    Abort
    (Returning id)

findUserByUsername :: Connection.Connection -> Text.Text -> IO (Either DbError User)
findUserByUsername conn uname = do
  result <- Session.run (Session.statement () (run $ select $ findByUsername uname)) conn
  case result of
    Right [user] -> pure $ Right user
    Right [] -> pure $ Left UserNotFound
    Right _ -> pure $ Left $ UnexpectedResult "findUserByUsername returned multiple results"
    Left err -> pure $ Left $ DatabaseError $ "Failed to find user by username: " <> Text.pack (show err)

findByUsername :: Text.Text -> Query UserExpr
findByUsername uname = do
  user <- each userSchema
  where_ $ username user ==. lit uname
  pure user

findUserById :: Connection.Connection -> UserId -> IO (Either DbError User)
findUserById conn uid = do
  result <- Session.run (Session.statement () (run $ select $ findByUserId uid)) conn
  case result of
    Right [user] -> pure $ Right user
    Right [] -> pure $ Left UserNotFound
    Right _ -> pure $ Left $ UnexpectedResult "findUserById returned multiple results"
    Left err -> pure $ Left $ DatabaseError $ "Failed to find user by id: " <> Text.pack (show err)

findByUserId :: UserId -> Query UserExpr
findByUserId uid = do
  user <- each userSchema
  where_ $ userId user ==. lit uid
  pure user
