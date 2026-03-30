module Db.User
  ( createUser,
    findUserByUsername,
    findUserById,
    setUserBanned,
    DbError (..),
    dbErrorToText,
    isUniqueViolation,
  )
where

import qualified Data.Text as Text
import Db.Schema (User, UserExpr, UserId, UserT (..), userSchema)
import qualified Hasql.Connection as Connection
import qualified Hasql.Session as Session
import Rel8 (Insert (Insert), OnConflict (Abort), Query, Returning (Returning), Update (Update), each, insert, lit, run, select, unsafeDefault, update, values, where_, (==.))

data DbError
  = UserAlreadyExists Text.Text
  | UserNotFound
  | DatabaseError Text.Text
  | UnexpectedResult Text.Text
  deriving (Show, Eq)

dbErrorToText :: DbError -> Text.Text
dbErrorToText (UserAlreadyExists username) = "User '" <> username <> "' already exists"
dbErrorToText UserNotFound = "User not found"
dbErrorToText (DatabaseError msg) = "Database error: " <> msg
dbErrorToText (UnexpectedResult msg) = "Unexpected result: " <> msg

isUniqueViolation :: Text.Text -> Bool
isUniqueViolation errMsg =
  Text.isInfixOf "unique" (Text.toLower errMsg)
    || Text.isInfixOf "duplicate" (Text.toLower errMsg)
    || Text.isInfixOf "already exists" (Text.toLower errMsg)

createUser :: Connection.Connection -> Text.Text -> Text.Text -> Maybe Text.Text -> IO (Either DbError User)
createUser conn username passwordHash bio = do
  result <-
    Session.run
      (Session.statement () (run $ insert $ insertUser username passwordHash bio))
      conn
  case result of
    Left err ->
      let errMsg = Text.pack (show err)
       in if isUniqueViolation errMsg
            then pure $ Left $ UserAlreadyExists username
            else pure $ Left $ DatabaseError $ "Failed to create user: " <> errMsg
    Right [user] -> pure $ Right user
    Right [] -> pure $ Left $ UnexpectedResult "User creation returned no results"
    Right _ -> pure $ Left $ UnexpectedResult "User creation returned unexpected multiple results"

insertUser :: Text.Text -> Text.Text -> Maybe Text.Text -> Insert (Query UserExpr)
insertUser username passwordHash bio =
  Insert
    userSchema
    ( values
        [ UserT
            unsafeDefault
            (lit username)
            (lit passwordHash)
            (lit bio)
            (lit False)
            (lit False)
            unsafeDefault
            unsafeDefault
        ]
    )
    Abort
    (Returning id)

findUserByUsername :: Connection.Connection -> Text.Text -> IO (Either DbError User)
findUserByUsername conn username = do
  result <- Session.run (Session.statement () (run $ select $ findByUsername username)) conn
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
findUserById conn userId = do
  result <- Session.run (Session.statement () (run $ select $ findByUserId userId)) conn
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

setUserBanned :: Connection.Connection -> UserId -> Bool -> IO (Either DbError ())
setUserBanned conn uid banned = do
  result <-
    Session.run
      (Session.statement () (run $ update $ setBanned uid banned))
      conn
  let action = if banned then "ban" else "unban"
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to " <> action <> " user: " <> Text.pack (show err)
    Right [] -> pure $ Left UserNotFound
    Right [_] -> do
      putStrLn $ Text.unpack action ++ " user successfully"
      pure $ Right ()
    Right _ -> pure $ Left $ UnexpectedResult "setUserBanned returned multiple results"

setBanned :: UserId -> Bool -> Update (Query UserExpr)
setBanned uid banned =
  Update
    userSchema
    (pure ())
    (\_ row -> row {isBanned = lit banned})
    (\_ row -> userId row ==. lit uid)
    (Returning id)
