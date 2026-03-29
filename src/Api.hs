module Api
  ( API
  , apiProxy
  , server
  ) where

import Servant
import Api.Auth (AuthAPI, authHandlers)
import Api.Tweet (TweetAPI, tweetHandlers)
import Api.Admin (AdminAPI, adminHandlers)
import Auth.Types (AppEnv)

-- | Combined API type: Auth + Tweet + Admin
type API = AuthAPI :<|> TweetAPI :<|> AdminAPI

-- | Proxy for the API type (needed by Servant to generate the server).
apiProxy :: Proxy API
apiProxy = Proxy

-- | Combined server: all handlers wired together.
server :: AppEnv -> Server API
server env =
       authHandlers env
  :<|> tweetHandlers env
  :<|> adminHandlers env
