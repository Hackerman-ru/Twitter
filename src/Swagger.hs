{-# LANGUAGE UndecidableInstances #-}
{-# OPTIONS_GHC -Wno-orphans #-}

module Swagger
  ( SwaggerAPI
  , swaggerApiProxy
  , swaggerServer
  ) where

import Api (API)
import Auth.Types (AuthProtected)
import Data.Swagger
  ( Swagger
  , SecurityScheme(..), SecuritySchemeType(..)
  , SecurityDefinitions(..)
  , SecurityRequirement(..)
  , ApiKeyParams(..), ApiKeyLocation(..)
  , info, title, version, description
  , securityDefinitions
  , security
  , allOperations
  )
import Data.Proxy (Proxy(..))
import qualified Data.HashMap.Strict.InsOrd as InsOrd
import Control.Lens ((&), (.~), (?~), (<>~))
import Servant ((:>))
import Servant.Swagger (toSwagger, HasSwagger(..))
import Servant.Swagger.UI (SwaggerSchemaUI, swaggerSchemaUIServer)
import Servant.Server (Server)

-- ============================================================
-- HasSwagger instance for AuthProtect "jwt-auth"
-- ============================================================

-- servant-swagger doesn't know how to handle AuthProtect out of the box.
-- We tell it: "AuthProtect 'jwt-auth' is like having a Bearer token header"
instance HasSwagger api => HasSwagger (AuthProtected :> api) where
  toSwagger _ = toSwagger (Proxy :: Proxy api)
    & allOperations . security <>~ [SecurityRequirement (InsOrd.singleton "Bearer" [])]

-- ============================================================
-- Swagger spec generation
-- ============================================================

-- | Generate the OpenAPI/Swagger specification for our API.
twitterSwagger :: Swagger
twitterSwagger = toSwagger (Proxy :: Proxy API)
  & info . title       .~ "Twitter API"
  & info . version     .~ "1.0.0"
  & info . description ?~ "Twitter-like social network backend API.\n\nAuthentication: Use POST /api/login to get a JWT token, then pass it as 'Bearer <token>' in the Authorization header."
  & securityDefinitions .~ SecurityDefinitions (InsOrd.singleton "Bearer" (SecurityScheme (SecuritySchemeApiKey (ApiKeyParams "Authorization" ApiKeyHeader)) Nothing))

-- ============================================================
-- Swagger UI endpoint
-- ============================================================

-- | Swagger UI served at /swagger
type SwaggerAPI = SwaggerSchemaUI "swagger" "swagger.json"

swaggerApiProxy :: Proxy SwaggerAPI
swaggerApiProxy = Proxy

-- | Swagger UI server: serves the interactive Swagger UI at /swagger
-- and the raw JSON spec at /swagger/swagger.json
swaggerServer :: Server SwaggerAPI
swaggerServer = swaggerSchemaUIServer twitterSwagger
