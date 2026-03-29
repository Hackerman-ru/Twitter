module Types
  ( -- * Re-exports from Db.Schema (domain types)
    module Db.Schema
  ) where

-- All domain types (User, Tweet, UserId, TweetId, etc.) are defined
-- in Db.Schema using Rel8's type-safe table definitions.
-- This module re-exports them for convenience.
import Db.Schema
