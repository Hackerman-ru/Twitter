module Api where

import Api.Auth (AuthAPI, authHandlers)
import Servant (Proxy (Proxy), Server)
import Types (AppEnv)

type API = AuthAPI

apiProxy :: Proxy API
apiProxy = Proxy

server :: AppEnv -> Server API
server env =
  authHandlers env
