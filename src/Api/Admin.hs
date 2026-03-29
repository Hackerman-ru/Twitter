module Api.Admin
  ( AdminAPI
  , adminHandlers
  ) where

import Servant
import Api.Types (MessageResponse(..))
import Auth.Types (AppEnv(..), AuthenticatedUser(..), AuthProtected)

-- ============================================================
-- Servant API Type
-- ============================================================

-- | Admin API definition (requires JWT auth + is_admin = true):
--   POST /api/admin/ban/:user_id    — ban a user
--   POST /api/admin/unban/:user_id  — unban a user
type AdminAPI =
       "api" :> "admin" :> "ban"   :> AuthProtected
                                   :> Capture "user_id" Int
                                   :> Post '[JSON] MessageResponse
  :<|> "api" :> "admin" :> "unban" :> AuthProtected
                                   :> Capture "user_id" Int
                                   :> Post '[JSON] MessageResponse

-- ============================================================
-- 🎓 ЗАДАНИЕ: Реализуй хендлеры для админских операций
-- ============================================================

-- | Объединённый хендлер для AdminAPI.
adminHandlers :: AppEnv -> Server AdminAPI
adminHandlers env =
       banHandler env
  :<|> unbanHandler env

-- | Вспомогательная функция: проверить, что пользователь — админ.
--
-- requireAdmin :: AuthenticatedUser -> Handler ()
-- requireAdmin user =
--   if authIsAdmin user
--     then pure ()
--     else throwError $ err403 { errBody = "Admin access required" }

-- | POST /api/admin/ban/:user_id — забанить пользователя.
--
-- Шаги:
--   1. user уже доступен (Servant проверил токен через AuthProtected)
--   2. Проверить, что user — админ (requireAdmin)
--   3. Проверить, что целевой пользователь существует (Db.User.findUserById)
--   4. Если не найден — 404
--   5. Нельзя банить самого себя — 400
--   6. Установить is_banned = True (Db.User.setUserBanned)
--   7. Вернуть MessageResponse "User banned successfully"
banHandler :: AppEnv -> AuthenticatedUser -> Int -> Handler MessageResponse
banHandler _env _user _targetUserId = do
  -- TODO: Реализуй бан пользователя
  error "banHandler: not implemented yet"

-- | POST /api/admin/unban/:user_id — разбанить пользователя.
--
-- Шаги:
--   1. user уже доступен (Servant проверил токен через AuthProtected)
--   2. Проверить, что user — админ (requireAdmin)
--   3. Проверить, что целевой пользователь существует (Db.User.findUserById)
--   4. Если не найден — 404
--   5. Установить is_banned = False (Db.User.setUserBanned)
--   6. Вернуть MessageResponse "User unbanned successfully"
unbanHandler :: AppEnv -> AuthenticatedUser -> Int -> Handler MessageResponse
unbanHandler _env _user _targetUserId = do
  -- TODO: Реализуй разбан пользователя
  error "unbanHandler: not implemented yet"
