module Auth.Jwt
  ( generateToken
  , validateToken
  , blacklistToken
  , isTokenBlacklisted
  , mkJwtAuthHandler
  ) where

import Auth.Types (AuthenticatedUser(..), AppEnv(..))
import Config (AppConfig(..))
import Db.Schema (UserId(..))
import Data.Text (Text)
import Data.ByteString (ByteString)
import qualified Hasql.Connection as Hasql
import Network.Wai (Request, requestHeaders)
import Servant (err401, errBody)
import Servant.Server.Experimental.Auth (AuthHandler)
import qualified Servant.Server.Experimental.Auth as SA

-- ============================================================
-- 🎓 ЗАДАНИЕ: Реализуй JWT-аутентификацию
-- ============================================================
--
-- Этот модуль отвечает за генерацию и валидацию JWT-токенов,
-- а также за создание AuthHandler для Servant.
--
-- Рекомендуемые библиотеки:
--   - jose (Crypto.JOSE, Crypto.JWT) — полноценная JWT библиотека
--   - или можно использовать более простой подход с HMAC-подписью
--
-- JWT payload должен содержать:
--   { "user_id": 42, "username": "alice", "is_admin": false, "exp": 1234567890 }
--
-- Полезные импорты (раскомментируй нужные):
--   import qualified Data.Aeson as Aeson
--   import qualified Data.ByteString.Lazy as LBS
--   import qualified Data.Text as T
--   import qualified Data.Text.Encoding as TE
--   import Data.Time.Clock (getCurrentTime, addUTCTime, UTCTime)
--   import Data.Time.Clock.POSIX (utcTimeToPOSIXSeconds, posixSecondsToUTCTime)
--   import Data.CaseInsensitive (mk)

-- | Сгенерировать JWT-токен для пользователя.
--
-- Шаги:
--   1. Получить текущее время (getCurrentTime)
--   2. Вычислить время истечения: now + configJwtExpiry config
--   3. Создать JWT claims с полями: user_id, username, is_admin, exp
--   4. Подписать claims с помощью configJwtSecret из конфига
--   5. Вернуть токен как Text
generateToken :: AppConfig -> AuthenticatedUser -> IO Text
generateToken _config _user = do
  -- TODO: Реализуй генерацию JWT-токена
  error "generateToken: not implemented yet"

-- | Валидировать JWT-токен и извлечь данные пользователя.
--
-- Шаги:
--   1. Разделить токен на 3 части по '.'
--   2. Проверить подпись (HMAC)
--   3. Декодировать payload из Base64url
--   4. Проверить, что токен не истёк (exp > now)
--   5. Проверить, что токен не в blacklist (isTokenBlacklisted)
--   6. Извлечь AuthenticatedUser из payload
--
-- Возвращает Nothing если токен невалиден или истёк.
validateToken :: AppConfig -> Hasql.Connection -> Text -> IO (Maybe AuthenticatedUser)
validateToken _config _conn _token = do
  -- TODO: Реализуй валидацию JWT-токена
  error "validateToken: not implemented yet"

-- | Добавить токен в blacklist (для logout).
--
-- Используй Rel8 insert в таблицу jwt_blacklist:
--
--   import Db.Schema (BlacklistedTokenT(..), blacklistedTokenSchema)
--   import Rel8 (insert, Insert(..), values, litTable, unsafeDefault, Returning(..), OnConflict(..))
--
--   insert $ Insert
--     { into       = blacklistedTokenSchema
--     , rows       = values [ BlacklistedTokenT { btId = unsafeDefault, btToken = lit token, btExpiresAt = lit expiresAt } ]
--     , onConflict = Abort
--     , returning  = NumberOfRowsAffected
--     }
blacklistToken :: Hasql.Connection -> Text -> IO ()
blacklistToken _conn _token = do
  -- TODO: Реализуй добавление токена в blacklist через Rel8
  error "blacklistToken: not implemented yet"

-- | Проверить, есть ли токен в blacklist.
--
-- Используй Rel8 select + where_:
--
--   import Db.Schema (BlacklistedTokenT(..), blacklistedTokenSchema)
--   import Rel8 (each, where_, (==.), lit, countRows)
--
--   blacklistQuery :: Text -> Query (Expr Int64)
--   blacklistQuery token = countRows $ do
--     bt <- each blacklistedTokenSchema
--     where_ $ btToken bt ==. lit token
--     pure bt
--
-- Возвращает True если токен заблокирован.
isTokenBlacklisted :: Hasql.Connection -> Text -> IO Bool
isTokenBlacklisted _conn _token = do
  -- TODO: Реализуй проверку blacklist через Rel8
  error "isTokenBlacklisted: not implemented yet"

-- | Создать Servant AuthHandler для JWT-аутентификации.
--
-- Это ключевая функция, которая связывает JWT-валидацию с Servant.
-- Servant вызывает этот handler автоматически для каждого запроса
-- к защищённому эндпоинту (помеченному AuthProtected).
--
-- Шаги:
--   1. Извлечь заголовок "Authorization" из Request
--   2. Отрезать префикс "Bearer "
--   3. Вызвать validateToken
--   4. Если токен валиден — вернуть AuthenticatedUser
--   5. Если нет — выбросить err401
--
-- Подсказка:
--   let mAuthHeader = lookup "Authorization" (requestHeaders req)
--   -- mAuthHeader :: Maybe ByteString
--
-- Пример реализации:
--   mkJwtAuthHandler :: AppEnv -> AuthHandler Request AuthenticatedUser
--   mkJwtAuthHandler env = SA.mkAuthHandler $ \req -> do
--     let mHeader = lookup "Authorization" (requestHeaders req)
--     case mHeader of
--       Nothing -> throwError err401
--       Just header -> do
--         let token = ... -- отрезать "Bearer " и декодировать в Text
--         mUser <- liftIO $ validateToken (envConfig env) (envConnection env) token
--         case mUser of
--           Nothing   -> throwError $ err401 { errBody = "Invalid or expired token" }
--           Just user -> pure user
mkJwtAuthHandler :: AppEnv -> AuthHandler Request AuthenticatedUser
mkJwtAuthHandler _env = SA.mkAuthHandler $ \_req -> do
  -- TODO: Реализуй извлечение и валидацию токена из HTTP-запроса
  error "mkJwtAuthHandler: not implemented yet"
