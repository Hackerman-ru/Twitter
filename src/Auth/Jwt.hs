module Auth.Jwt (generateToken, mkJwtAuthHandler) where

import Auth.Types (AuthenticatedUser (..))
import Config (AppConfig (..))
import Control.Monad.IO.Class (liftIO)
import qualified Crypto.JOSE.JWK as JOSE
import qualified Data.ByteString as BS
import qualified Data.ByteString.Lazy as BSL
import qualified Data.Text as Text
import Data.Text.Encoding (decodeUtf8, encodeUtf8)
import Data.Time.Clock (addUTCTime, getCurrentTime)
import Network.Wai (Request, requestHeaders)
import Servant (err401, errBody, throwError)
import Servant.Auth.Server (JWTSettings, defaultJWTSettings, makeJWT, verifyJWT)
import Servant.Server.Experimental.Auth (AuthHandler, mkAuthHandler)
import Types (AppEnv (..))

generateToken :: AppConfig -> AuthenticatedUser -> IO Text.Text
generateToken config user = do
  now <- getCurrentTime
  let jwtSettings = makeJWTSettings config
      expiry = addUTCTime (fromIntegral $ configJwtExpiry config) now
  result <- makeJWT user jwtSettings (Just expiry)
  case result of
    Left err -> error $ "Failed to generate JWT: " ++ show err
    Right token -> return $ decodeUtf8 $ BSL.toStrict token

makeJWTSettings :: AppConfig -> JWTSettings
makeJWTSettings config =
  let secret = JOSE.fromOctets $ encodeUtf8 $ configJwtSecret config
   in defaultJWTSettings secret

mkJwtAuthHandler :: AppEnv -> AuthHandler Request AuthenticatedUser
mkJwtAuthHandler env = mkAuthHandler $ \req -> do
  let mHeader = lookup "Authorization" (requestHeaders req)
  case mHeader of
    Nothing -> throwError err401 {errBody = "Missing Authorization header"}
    Just header -> do
      let token = extractToken header
      case token of
        Nothing -> throwError err401 {errBody = "Invalid Authorization header format"}
        Just t -> do
          let jwtSettings = makeJWTSettings (envConfig env)
          result <- liftIO $ verifyJWT jwtSettings (BSL.toStrict t)
          case result of
            Nothing -> throwError err401 {errBody = "Invalid or expired token"}
            Just user -> return user

extractToken :: BS.ByteString -> Maybe BSL.ByteString
extractToken header =
  let headerText = decodeUtf8 header
      prefix = "Bearer "
   in if Text.isPrefixOf prefix headerText
        then Just $ BSL.fromStrict $ encodeUtf8 $ Text.drop (Text.length prefix) headerText
        else Nothing
