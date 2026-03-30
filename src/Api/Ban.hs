module Api.Ban where

import Api.Types (BanTagRequest (..), BanUserRequest (..), MessageResponse (..))
import qualified Auth.Types as AuthT
import Control.Monad (unless)
import Control.Monad.IO.Class (liftIO)
import Data.ByteString.Lazy (fromStrict)
import Data.Text.Encoding (encodeUtf8)
import qualified Db.Ban as Ban
import qualified Db.Schema as Schema
import Db.User (DbError (..), dbErrorToText, findUserById)
import Servant
import Types (AppEnv (..))

type BanAPI =
  "api" :> "ban" :> "user" :> AuthT.AuthProtected :> ReqBody '[JSON] BanUserRequest :> Post '[JSON] MessageResponse
    :<|> "api" :> "unban" :> "user" :> AuthT.AuthProtected :> ReqBody '[JSON] BanUserRequest :> Post '[JSON] MessageResponse
    :<|> "api" :> "ban" :> "tag" :> AuthT.AuthProtected :> ReqBody '[JSON] BanTagRequest :> Post '[JSON] MessageResponse
    :<|> "api" :> "unban" :> "tag" :> AuthT.AuthProtected :> ReqBody '[JSON] BanTagRequest :> Post '[JSON] MessageResponse

banHandlers :: AppEnv -> Server BanAPI
banHandlers env =
  banUserHandler env
    :<|> unbanUserHandler env
    :<|> banTagHandler env
    :<|> unbanTagHandler env

requireAdmin :: AppEnv -> AuthT.AuthenticatedUser -> Handler ()
requireAdmin env authUser = do
  result <- liftIO $ findUserById (envConnection env) (Schema.UserId $ AuthT.userId authUser)
  case result of
    Left _ -> throwError $ err401 {errBody = "User not found"}
    Right user ->
      unless (Schema.isAdmin user) $
        throwError $
          err403 {errBody = "Admin access required"}

dbErr :: DbError -> Handler a
dbErr e = throwError $ err500 {errBody = fromStrict $ encodeUtf8 $ dbErrorToText e}

banUserHandler :: AppEnv -> AuthT.AuthenticatedUser -> BanUserRequest -> Handler MessageResponse
banUserHandler env authUser req = do
  requireAdmin env authUser
  result <- liftIO $ Ban.banUser (envConnection env) (Schema.UserId $ userId req)
  either dbErr (const $ pure $ MessageResponse "User banned") result

unbanUserHandler :: AppEnv -> AuthT.AuthenticatedUser -> BanUserRequest -> Handler MessageResponse
unbanUserHandler env authUser req = do
  requireAdmin env authUser
  result <- liftIO $ Ban.unbanUser (envConnection env) (Schema.UserId $ userId req)
  either dbErr (const $ pure $ MessageResponse "User unbanned") result

banTagHandler :: AppEnv -> AuthT.AuthenticatedUser -> BanTagRequest -> Handler MessageResponse
banTagHandler env authUser req = do
  requireAdmin env authUser
  result <- liftIO $ Ban.banTag (envConnection env) (tag req)
  either dbErr (const $ pure $ MessageResponse "Tag banned") result

unbanTagHandler :: AppEnv -> AuthT.AuthenticatedUser -> BanTagRequest -> Handler MessageResponse
unbanTagHandler env authUser req = do
  requireAdmin env authUser
  result <- liftIO $ Ban.unbanTag (envConnection env) (tag req)
  either dbErr (const $ pure $ MessageResponse "Tag unbanned") result
