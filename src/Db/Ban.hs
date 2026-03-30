module Db.Ban
  ( banUser,
    unbanUser,
    getBannedUserIds,
    banTag,
    unbanTag,
    getBannedTags,
  )
where

import qualified Data.Text as Text
import Db.Schema (BannedTagT (..), BannedUserT (..), UserId, bannedTagSchema, bannedUserSchema)
import Db.User (DbError (..))
import qualified Hasql.Connection as Connection
import qualified Hasql.Session as Session
import Rel8 (Delete (..), Expr, Insert (..), OnConflict (DoNothing), Query, Returning (Returning), delete, each, insert, lit, run, select, unsafeDefault, values, (==.))

banUser :: Connection.Connection -> UserId -> IO (Either DbError ())
banUser conn uid = do
  result <- Session.run (Session.statement () (run $ insert ins)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to ban user: " <> Text.pack (show err)
    Right _ -> pure $ Right ()
  where
    ins =
      Insert
        bannedUserSchema
        (values [BannedUserT unsafeDefault (lit uid) unsafeDefault])
        DoNothing
        (Returning id)

unbanUser :: Connection.Connection -> UserId -> IO (Either DbError ())
unbanUser conn uid = do
  result <- Session.run (Session.statement () (run $ delete del)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to unban user: " <> Text.pack (show err)
    Right [] -> pure $ Left UserNotFound
    Right _ -> pure $ Right ()
  where
    del :: Delete (Query (BannedUserT Expr))
    del =
      Delete
        bannedUserSchema
        (pure ())
        (\_ row -> bannedUserUserId row ==. lit uid)
        (Returning id)

getBannedUserIds :: Connection.Connection -> IO (Either DbError [UserId])
getBannedUserIds conn = do
  result <- Session.run (Session.statement () (run $ select allBannedUserIds)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to get banned users: " <> Text.pack (show err)
    Right ids -> pure $ Right ids

allBannedUserIds :: Query (Expr UserId)
allBannedUserIds = bannedUserUserId <$> each bannedUserSchema

banTag :: Connection.Connection -> Text.Text -> IO (Either DbError ())
banTag conn tag = do
  result <- Session.run (Session.statement () (run $ insert ins)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to ban tag: " <> Text.pack (show err)
    Right _ -> pure $ Right ()
  where
    ins =
      Insert
        bannedTagSchema
        (values [BannedTagT unsafeDefault (lit tag) unsafeDefault])
        DoNothing
        (Returning id)

unbanTag :: Connection.Connection -> Text.Text -> IO (Either DbError ())
unbanTag conn tag = do
  result <- Session.run (Session.statement () (run $ delete del)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to unban tag: " <> Text.pack (show err)
    Right [] -> pure $ Left $ DatabaseError "Tag not found in ban list"
    Right _ -> pure $ Right ()
  where
    del :: Delete (Query (BannedTagT Expr))
    del =
      Delete
        bannedTagSchema
        (pure ())
        (\_ row -> bannedTagTag row ==. lit tag)
        (Returning id)

getBannedTags :: Connection.Connection -> IO (Either DbError [Text.Text])
getBannedTags conn = do
  result <- Session.run (Session.statement () (run $ select allBannedTags)) conn
  case result of
    Left err -> pure $ Left $ DatabaseError $ "Failed to get banned tags: " <> Text.pack (show err)
    Right ts -> pure $ Right ts

allBannedTags :: Query (Expr Text.Text)
allBannedTags = bannedTagTag <$> each bannedTagSchema
