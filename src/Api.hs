module Api where

import Api.Auth (AuthAPI, authHandlers)
import Api.Ban (BanAPI, banHandlers)
import Api.Tweet (TweetAPI, tweetHandlers)
import Servant (Proxy (Proxy), Server, type (:<|>) (..))
import Types (AppEnv)

type API = AuthAPI :<|> TweetAPI :<|> BanAPI

apiProxy :: Proxy API
apiProxy = Proxy

server :: AppEnv -> Server API
server env =
  authHandlers env
    :<|> tweetHandlers env
    :<|> banHandlers env
