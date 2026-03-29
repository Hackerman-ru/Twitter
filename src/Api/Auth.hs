module Api.Auth
  ( AuthAPI
  , authHandlers
  ) where

import Servant
import Api.Types
  ( RegisterRequest(..)
  , LoginRequest(..)
  , AuthResponse(..)
  , MessageResponse(..)
  )
import Auth.Types (AppEnv(..), AuthenticatedUser(..), AuthProtected)

-- ============================================================
-- Servant API Type (готово — не нужно менять)
-- ============================================================

-- | Auth API definition:
--   POST /api/register  — register a new user (public)
--   POST /api/login     — login and get JWT token (public)
--   POST /api/logout    — invalidate current JWT token (requires auth via AuthProtect)
--
-- Обрати внимание: register и login — публичные (без AuthProtected),
-- а logout — защищённый (AuthProtected передаёт AuthenticatedUser в хендлер).
type AuthAPI =
       "api" :> "register" :> ReqBody '[JSON] RegisterRequest
                           :> Post '[JSON] MessageResponse
  :<|> "api" :> "login"    :> ReqBody '[JSON] LoginRequest
                           :> Post '[JSON] AuthResponse
  :<|> "api" :> "logout"   :> AuthProtected
                           :> Post '[JSON] MessageResponse

-- ============================================================
-- 🎓 ЗАДАНИЕ: Реализуй хендлеры аутентификации
-- ============================================================

-- | Объединённый хендлер для AuthAPI.
-- Servant ожидает, что порядок хендлеров совпадает с порядком в типе API.
authHandlers :: AppEnv -> Server AuthAPI
authHandlers env =
       registerHandler env
  :<|> loginHandler env
  :<|> logoutHandler env

-- | POST /api/register
--
-- Шаги:
--   1. Проверить, что username не пустой и password достаточно длинный (>= 6 символов)
--   2. Проверить, что пользователь с таким username ещё не существует
--      (используй Db.User.findUserByUsername)
--   3. Захешировать пароль с помощью bcrypt:
--        import Crypto.BCrypt (hashPasswordUsingPolicy, slowerBcryptHashingPolicy)
--        mHash <- hashPasswordUsingPolicy slowerBcryptHashingPolicy (TE.encodeUtf8 password)
--   4. Создать пользователя в БД (Db.User.createUser)
--   5. Вернуть MessageResponse с сообщением об успехе
--
-- Ошибки:
--   - 400 Bad Request: пустой username или короткий пароль
--   - 409 Conflict: пользователь уже существует
--
-- Подсказка для возврата ошибок в Servant:
--   throwError $ err400 { errBody = "Username is required" }
registerHandler :: AppEnv -> RegisterRequest -> Handler MessageResponse
registerHandler _env _req = do
  -- TODO: Реализуй регистрацию
  error "registerHandler: not implemented yet"

-- | POST /api/login
--
-- Шаги:
--   1. Найти пользователя по username (Db.User.findUserByUsername)
--   2. Если не найден — вернуть 401
--   3. Проверить, что пользователь не забанен (userIsBanned)
--      Если забанен — вернуть 403 с сообщением "User is banned"
--   4. Проверить пароль через bcrypt:
--        import Crypto.BCrypt (validatePassword)
--        let valid = validatePassword (TE.encodeUtf8 storedHash) (TE.encodeUtf8 password)
--   5. Если пароль неверный — вернуть 401
--   6. Сгенерировать JWT-токен (Auth.Jwt.generateToken)
--   7. Вернуть AuthResponse с токеном
--
-- Ошибки:
--   - 401 Unauthorized: неверный username или пароль
--   - 403 Forbidden: пользователь забанен
loginHandler :: AppEnv -> LoginRequest -> Handler AuthResponse
loginHandler _env _req = do
  -- TODO: Реализуй логин
  error "loginHandler: not implemented yet"

-- | POST /api/logout
--
-- Благодаря AuthProtected, Servant уже проверил JWT-токен за тебя!
-- Хендлер получает AuthenticatedUser как аргумент — это значит, что
-- пользователь точно авторизован.
--
-- Шаги:
--   1. AuthenticatedUser уже доступен (Servant проверил токен)
--   2. Нужно добавить токен в blacklist (Auth.Jwt.blacklistToken)
--      Но для этого нужен сам токен... Есть два варианта:
--      a) Добавить поле authToken в AuthenticatedUser (чтобы middleware его сохранял)
--      b) Или просто вернуть успех (клиент удалит токен сам)
--   3. Вернуть MessageResponse "Logged out successfully"
--
-- Для простоты можно начать с варианта (b) — просто вернуть успех.
-- Потом можно усложнить, добавив blacklist.
logoutHandler :: AppEnv -> AuthenticatedUser -> Handler MessageResponse
logoutHandler _env _user = do
  -- TODO: Реализуй logout
  error "logoutHandler: not implemented yet"
