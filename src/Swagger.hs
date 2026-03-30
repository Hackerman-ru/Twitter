{-# OPTIONS_GHC -Wno-orphans #-}

module Swagger
  ( SwaggerAPI,
    swaggerApiProxy,
    swaggerServer,
  )
where

import Api (API)
import Auth.Types (AuthProtected)
import Control.Lens ((&), (.~), (<>~), (?~))
import qualified Data.HashMap.Strict.InsOrd as InsOrd
import Data.Proxy (Proxy (..))
import Data.Swagger
  ( ApiKeyLocation (..),
    ApiKeyParams (..),
    SecurityDefinitions (..),
    SecurityRequirement (..),
    SecurityScheme (..),
    SecuritySchemeType (..),
    Swagger,
    allOperations,
    description,
    info,
    security,
    securityDefinitions,
    title,
    version,
  )
import Servant ((:>))
import Servant.Server (Server)
import Servant.Swagger (HasSwagger (..), toSwagger)
import Servant.Swagger.UI (SwaggerSchemaUI, swaggerSchemaUIServer)

instance (HasSwagger api) => HasSwagger (AuthProtected :> api) where
  toSwagger _ =
    toSwagger (Proxy :: Proxy api)
      & allOperations . security <>~ [SecurityRequirement (InsOrd.singleton "Bearer" [])]

projectSwagger :: Swagger
projectSwagger =
  toSwagger (Proxy :: Proxy API)
    & info . title .~ "Project API"
    & info . version .~ "1.0.0"
    & info . description ?~ "Social network backend API.\n\nAuthentication: Use POST /api/login to get a JWT token, then pass it as 'Bearer <token>' in the Authorization header."
    & securityDefinitions .~ SecurityDefinitions (InsOrd.singleton "Bearer" (SecurityScheme (SecuritySchemeApiKey (ApiKeyParams "Authorization" ApiKeyHeader)) Nothing))

type SwaggerAPI = SwaggerSchemaUI "swagger" "swagger.json"

swaggerApiProxy :: Proxy SwaggerAPI
swaggerApiProxy = Proxy

swaggerServer :: Server SwaggerAPI
swaggerServer = swaggerSchemaUIServer projectSwagger
