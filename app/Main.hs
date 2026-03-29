module Main (main) where

import Config (loadConfig)
import App (startApp)

main :: IO ()
main = do
  putStrLn "=== Twitter Backend ==="
  config <- loadConfig
  startApp config
