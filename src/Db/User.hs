module Db.User
  ( createUser
  , findUserByUsername
  , findUserById
  , setUserBanned
  ) where

import Db.Schema
  ( UserT(..), User, UserExpr
  , UserId(..), userSchema
  )
import Data.Text (Text)
import Data.Int (Int32)
import qualified Hasql.Connection as Hasql
import qualified Hasql.Session as Session
import qualified Hasql.Statement as Statement
import Rel8
  ( each, where_, (==.), lit, select, insert, update
  , Insert(..), Update(..), Returning(..), OnConflict(..)
  , Query, Expr, Result
  )

-- ============================================================
-- 🎓 ЗАДАНИЕ: Реализуй Rel8-запросы для работы с пользователями
-- ============================================================
--
-- Этот модуль содержит все операции с таблицей `users` через Rel8.
--
-- Rel8 — это type-safe query builder поверх Hasql.
-- Основные концепции:
--
--   1. `each userSchema` — SELECT * FROM users (возвращает Query UserExpr)
--   2. `where_` — фильтрация (аналог WHERE)
--   3. `(==.)` — сравнение SQL-выражений
--   4. `lit` — превращает Haskell-значение в SQL-выражение (Expr)
--   5. `select` — превращает Query в Hasql Statement
--   6. `insert` — INSERT запрос
--   7. `update` — UPDATE запрос
--
-- Для выполнения запроса используй:
--   result <- Session.run (Session.statement () (select query)) conn
--   case result of
--     Left err    -> error (show err)  -- или throwError
--     Right users -> pure users
--
-- Полезные импорты (раскомментируй нужные):
--   import Rel8 (each, where_, (==.), lit, select, insert, update, values, litTable)
--   import Rel8 (Insert(..), Update(..), Returning(..), OnConflict(..))
--   import qualified Hasql.Session as Session

-- | Создать нового пользователя в БД.
--
-- В Rel8 INSERT выглядит так:
--
--   insert $ Insert
--     { into       = userSchema
--     , rows       = values [ litTable UserT { ... } ]
--     , onConflict = Abort        -- или DoNothing
--     , returning  = Returning id -- или NumberOfRowsAffected
--     }
--
-- Проблема: SERIAL колонка `id` генерируется БД, а `created_at` имеет DEFAULT.
-- Для этого в Rel8 используется `unsafeDefault` (из Rel8) для колонок с DEFAULT:
--
--   import Rel8 (unsafeDefault)
--
--   rows = values
--     [ UserT
--         { userId        = unsafeDefault  -- БД сгенерирует SERIAL
--         , userName      = lit username
--         , userPassword  = lit passwordHash
--         , userBio       = lit bio
--         , userIsAdmin   = lit False
--         , userIsBanned  = lit False
--         , userCreatedAt = unsafeDefault  -- БД подставит NOW()
--         }
--     ]
--   returning = Returning (\u -> u)  -- вернуть вставленную строку
--
-- Пароль должен быть уже захеширован (bcrypt) до вызова этой функции!
createUser :: Hasql.Connection -> Text -> Text -> Maybe Text -> IO User
createUser _conn _username _passwordHash _bio = do
  -- TODO: Реализуй создание пользователя через Rel8 insert
  error "createUser: not implemented yet"

-- | Найти пользователя по username.
--
-- В Rel8 SELECT с WHERE выглядит так:
--
--   findByUsername :: Text -> Query UserExpr
--   findByUsername username = do
--     user <- each userSchema          -- SELECT * FROM users
--     where_ $ userName user ==. lit username  -- WHERE username = ?
--     pure user
--
-- Затем выполни запрос:
--   result <- Session.run (Session.statement () (select (findByUsername username))) conn
--   case result of
--     Right [user] -> pure (Just user)
--     Right _      -> pure Nothing
--     Left err     -> error (show err)
findUserByUsername :: Hasql.Connection -> Text -> IO (Maybe User)
findUserByUsername _conn _username = do
  -- TODO: Реализуй поиск пользователя по username через Rel8
  error "findUserByUsername: not implemented yet"

-- | Найти пользователя по ID.
--
-- Аналогично findUserByUsername, но фильтруем по userId:
--
--   findById :: UserId -> Query UserExpr
--   findById uid = do
--     user <- each userSchema
--     where_ $ userId user ==. lit uid
--     pure user
findUserById :: Hasql.Connection -> UserId -> IO (Maybe User)
findUserById _conn _uid = do
  -- TODO: Реализуй поиск пользователя по ID через Rel8
  error "findUserById: not implemented yet"

-- | Установить/снять бан пользователя.
--
-- В Rel8 UPDATE выглядит так:
--
--   update $ Update
--     { target = userSchema
--     , from   = pure ()                    -- нет JOIN
--     , set    = \_ row -> row { userIsBanned = lit banned }
--     , updateWhere = \_ row -> userId row ==. lit uid
--     , returning   = NumberOfRowsAffected
--     }
--
-- Обрати внимание на `set`: это функция, которая принимает
-- "from" значение и текущую строку, и возвращает обновлённую строку.
-- Мы меняем только `userIsBanned`, остальные поля остаются как есть.
setUserBanned :: Hasql.Connection -> UserId -> Bool -> IO ()
setUserBanned _conn _uid _banned = do
  -- TODO: Реализуй бан/разбан пользователя через Rel8 update
  error "setUserBanned: not implemented yet"
