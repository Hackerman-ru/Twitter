module App
  ( startApp,
  )
where

import Api (API, server)
import Auth.Jwt (mkJwtAuthHandler)
import Auth.Types (AuthenticatedUser)
import Config (AppConfig (..))
import Db.Init (getConnection, initDb)
import Network.Wai (Request)
import Network.Wai.Handler.Warp (run)
import Network.Wai.Middleware.RequestLogger (logStdoutDev)
import Servant (Context (..), Proxy (..), serveWithContext, type (:<|>) (..))
import Servant.Server.Experimental.Auth (AuthHandler)
import Swagger (SwaggerAPI, swaggerServer)
import Types (AppEnv (..))

type FullAPI = SwaggerAPI :<|> API

fullApiProxy :: Proxy FullAPI
fullApiProxy = Proxy

startApp :: AppConfig -> IO ()
startApp config = do
  putStrLn $ "[APP] Connecting to database at " ++ show (configDbHost config) ++ ":" ++ show (configDbPort config)

  Right pgConn <- getConnection config
  putStrLn "[APP] Connected to database"
  _ <- initDb pgConn

  let env =
        AppEnv
          { envConfig = config,
            envConnection = pgConn
          }

  let jwtAuthHandler :: AuthHandler Request AuthenticatedUser
      jwtAuthHandler = mkJwtAuthHandler env

      ctx = jwtAuthHandler :. EmptyContext

  let port = configPort config
  putStrLn $ "[APP] Starting server on port " ++ show port
  putStrLn $ "[APP] API available at http://localhost:" ++ show port ++ "/api"
  putStrLn $ "[APP] Swagger UI at http://localhost:" ++ show port ++ "/swagger"

  run port $ logStdoutDev $ serveWithContext fullApiProxy ctx (swaggerServer :<|> server env)
