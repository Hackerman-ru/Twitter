module App
  ( startApp
  ) where

import Config (AppConfig(..))
import Auth.Types (AppEnv(..), AuthenticatedUser)
import Auth.Jwt (mkJwtAuthHandler)
import Api (API, apiProxy, server)
import Swagger (SwaggerAPI, swaggerServer)
import Db.Init (connectPg, connectHasql, initDb)
import Servant (Context(..), serveWithContext, (:<|>)(..), Proxy(..))
import Servant.Server.Experimental.Auth (AuthHandler)
import Network.Wai (Request)
import Network.Wai.Handler.Warp (run)
import Network.Wai.Middleware.RequestLogger (logStdoutDev)

-- | Combined API: Swagger UI + main API
type FullAPI = SwaggerAPI :<|> API

fullApiProxy :: Proxy FullAPI
fullApiProxy = Proxy

-- | Start the application:
--   1. Connect to PostgreSQL (both postgresql-simple and Hasql)
--   2. Run database migrations (create tables via postgresql-simple)
--   3. Build the AppEnv
--   4. Create the Servant auth context (with JWT AuthHandler)
--   5. Start the Warp HTTP server with Servant + Swagger UI
startApp :: AppConfig -> IO ()
startApp config = do
  putStrLn $ "[APP] Connecting to database at " ++ show (configDbHost config) ++ ":" ++ show (configDbPort config)

  -- postgresql-simple connection (for DDL migrations only)
  pgConn <- connectPg config
  putStrLn "[APP] Running database migrations..."
  initDb pgConn

  -- Hasql connection (for Rel8 queries)
  hasqlConn <- connectHasql config
  putStrLn "[APP] Hasql connection established."

  let env = AppEnv
        { envConfig       = config
        , envPgConnection = pgConn
        , envConnection   = hasqlConn
        }

  -- Create the auth context: Servant needs an AuthHandler to handle
  -- AuthProtect "jwt-auth" endpoints.
  let jwtAuthHandler :: AuthHandler Request AuthenticatedUser
      jwtAuthHandler = mkJwtAuthHandler env

      ctx = jwtAuthHandler :. EmptyContext

  let port = configPort config
  putStrLn $ "[APP] Starting server on port " ++ show port
  putStrLn $ "[APP] API available at http://localhost:" ++ show port ++ "/api"
  putStrLn $ "[APP] Swagger UI at http://localhost:" ++ show port ++ "/swagger"

  run port $ logStdoutDev $ serveWithContext fullApiProxy ctx
    (swaggerServer :<|> server env)
