module Api.Auth where

import Api.Types
import Auth.Jwt (generateToken)
import qualified Auth.Types as AuthT
import Control.Monad (unless)
import Control.Monad.IO.Class (liftIO)
import Data.ByteString.Lazy (fromStrict)
import Data.Password.Bcrypt
import qualified Data.Text as Text
import Data.Text.Encoding (encodeUtf8)
import qualified Db.Schema as Schema
import Db.User (DbError (UserAlreadyExists, UserNotFound), createUser, dbErrorToText, findUserById, findUserByUsername)
import Servant
import Types (AppEnv (envConfig), envConnection)

type AuthAPI =
  "api"
    :> "register"
    :> ReqBody '[JSON] RegisterRequest
    :> Post '[JSON] MessageResponse
    :<|> "api"
      :> "login"
      :> ReqBody '[JSON] LoginRequest
      :> Post '[JSON] AuthResponse
    :<|> "api"
      :> "me"
      :> AuthT.AuthProtected
      :> Get '[JSON] UsernameResponse
    :<|> "api"
      :> "logout"
      :> AuthT.AuthProtected
      :> Post '[JSON] MessageResponse

authHandlers :: AppEnv -> Server AuthAPI
authHandlers env =
  registerHandler env
    :<|> loginHandler env
    :<|> meHandler env
    :<|> logoutHandler env

registerHandler :: AppEnv -> RegisterRequest -> Handler MessageResponse
registerHandler env (RegisterRequest username password bio) = do
  unless (username /= "") $
    throwError $
      err400 {errBody = "Username is empty"}

  unless (Text.length password >= 6) $
    throwError $
      err400 {errBody = "Password is too short"}

  hash <- hashPassword (mkPassword password)
  result <- liftIO $ createUser (envConnection env) username (unPasswordHash hash) bio
  either handleDbError (const $ return $ MessageResponse "success") result
  where
    handleDbError :: DbError -> Handler MessageResponse
    handleDbError (UserAlreadyExists _) =
      throwError $ err409 {errBody = "Username already taken"}
    handleDbError err =
      throwError $ err500 {errBody = fromStrict $ encodeUtf8 $ dbErrorToText err}

loginHandler :: AppEnv -> LoginRequest -> Handler AuthResponse
loginHandler env (LoginRequest uname password) = do
  result <- liftIO $ findUserByUsername (envConnection env) uname
  case result of
    Left (UserNotFound) ->
      throwError $ err404 {errBody = "User not found"}
    Left err ->
      throwError $ err500 {errBody = fromStrict $ encodeUtf8 $ dbErrorToText err}
    Right user -> do
      case checkPassword (mkPassword password) (PasswordHash (Schema.passwordHash user)) of
        PasswordCheckFail -> throwError $ err401 {errBody = "Invalid password"}
        PasswordCheckSuccess -> do
          token <- liftIO $ generateToken (envConfig env) (AuthT.AuthenticatedUser (Schema.getUserId $ Schema.userId user) (Schema.username user))
          return $ AuthResponse token

meHandler :: AppEnv -> AuthT.AuthenticatedUser -> Handler UsernameResponse
meHandler env authUser = do
  result <- liftIO $ findUserById (envConnection env) (Schema.UserId $ AuthT.userId authUser)
  case result of
    Left UserNotFound -> throwError $ err404 {errBody = "User not found"}
    Left err -> throwError $ err500 {errBody = fromStrict $ encodeUtf8 $ dbErrorToText err}
    Right user -> return $ UsernameResponse (Schema.username user)

logoutHandler :: AppEnv -> AuthT.AuthenticatedUser -> Handler MessageResponse
logoutHandler _env _authUser = do
  return $ MessageResponse "Logged out successfully"
