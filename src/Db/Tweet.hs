module Db.Tweet
  ( createTweet
  , deleteTweet
  , findTweetById
  , getTweetReplies
  , getTweetsPaginated
  , countTweets
  , countReplies
  ) where

import Db.Schema
  ( TweetT(..), Tweet, TweetExpr
  , TweetId(..), UserId(..), tweetSchema
  )
import Data.Text (Text)
import Data.Int (Int32, Int64)
import qualified Hasql.Connection as Hasql
import qualified Hasql.Session as Session
import Rel8
  ( each, where_, (==.), (&&.), lit, select, insert, delete
  , Insert(..), Delete(..), Returning(..), OnConflict(..)
  , Query, Expr, Result
  , not_, isNull, limit, offset, orderBy, desc
  , countRows, nullable, nullify
  )

-- ============================================================
-- 🎓 ЗАДАНИЕ: Реализуй Rel8-запросы для работы с твитами
-- ============================================================
--
-- Этот модуль содержит все операции с таблицей `tweets` через Rel8.
--
-- Ключевые Rel8-функции для этого модуля:
--
--   each tweetSchema     — SELECT * FROM tweets
--   where_               — WHERE clause
--   (==.), (&&.), (||.)  — SQL операторы сравнения
--   not_                 — SQL NOT
--   isNull.              — SQL IS NULL (для Maybe колонок)
--   lit                  — Haskell значение → SQL выражение
--   limit n              — LIMIT n
--   offset n             — OFFSET n
--   orderBy (desc f)     — ORDER BY f DESC
--   countRows            — SELECT COUNT(*)
--   nullable             — превращает Expr a в Expr (Maybe a)
--   nullify              — для работы с Maybe колонками
--
-- Пагинация в Rel8:
--   paginatedQuery :: Int64 -> Int64 -> Query TweetExpr -> Query TweetExpr
--   paginatedQuery lim off q = limit lim $ offset off q

-- | Создать новый твит.
--
-- В Rel8 INSERT:
--
--   insert $ Insert
--     { into       = tweetSchema
--     , rows       = values
--         [ TweetT
--             { tweetId        = unsafeDefault  -- SERIAL
--             , tweetAuthorId  = lit authorId
--             , tweetBody      = lit body
--             , tweetReplyTo   = lit replyTo    -- Maybe TweetId
--             , tweetIsPrivate = lit isPrivate
--             , tweetCreatedAt = unsafeDefault  -- DEFAULT NOW()
--             }
--         ]
--     , onConflict = Abort
--     , returning  = Returning (\t -> t)  -- вернуть вставленную строку
--     }
--
-- Важно:
--   - Если isPrivate = True, то replyTo ДОЛЖЕН быть Nothing
--     (иначе БД выбросит ошибку из-за CHECK constraint)
--   - Если replyTo задан, проверь что родительский твит существует
createTweet :: Hasql.Connection -> UserId -> Text -> Maybe TweetId -> Bool -> IO Tweet
createTweet _conn _authorId _body _replyTo _isPrivate = do
  -- TODO: Реализуй создание твита через Rel8 insert
  error "createTweet: not implemented yet"

-- | Удалить твит по ID (только свой!).
--
-- В Rel8 DELETE:
--
--   delete $ Delete
--     { from        = tweetSchema
--     , using       = pure ()
--     , deleteWhere = \_ tweet ->
--         tweetId tweet ==. lit tid &&. tweetAuthorId tweet ==. lit authorId
--     , returning   = NumberOfRowsAffected
--     }
--
-- Возвращает True если твит был удалён.
deleteTweet :: Hasql.Connection -> TweetId -> UserId -> IO Bool
deleteTweet _conn _tweetId _authorId = do
  -- TODO: Реализуй удаление твита через Rel8 delete
  error "deleteTweet: not implemented yet"

-- | Найти твит по ID.
--
--   findById :: TweetId -> Query TweetExpr
--   findById tid = do
--     tweet <- each tweetSchema
--     where_ $ tweetId tweet ==. lit tid
--     pure tweet
findTweetById :: Hasql.Connection -> TweetId -> IO (Maybe Tweet)
findTweetById _conn _tweetId = do
  -- TODO: Реализуй поиск твита по ID через Rel8
  error "findTweetById: not implemented yet"

-- | Получить ответы на твит постранично.
--
-- Запрос:
--   repliesQuery :: TweetId -> UserId -> Query TweetExpr
--   repliesQuery parentId currentUserId = do
--     tweet <- each tweetSchema
--     where_ $ tweetReplyTo tweet ==. lit (Just parentId)
--     -- Приватные твиты видны ТОЛЬКО их автору:
--     where_ $ not_ (tweetIsPrivate tweet) ||. tweetAuthorId tweet ==. lit currentUserId
--     pure tweet
--
-- Затем примени пагинацию:
--   orderBy (desc tweetCreatedAt) $ limit lim $ offset off $ repliesQuery ...
--
-- Параметры:
--   - tweetId: ID родительского твита
--   - currentUserId: ID текущего пользователя (для фильтрации приватных)
--   - lim: количество записей на странице
--   - off: смещение (вычисляется как (page - 1) * perPage)
getTweetReplies :: Hasql.Connection -> TweetId -> UserId -> Int64 -> Int64 -> IO [Tweet]
getTweetReplies _conn _tweetId _currentUserId _lim _off = do
  -- TODO: Реализуй получение ответов с пагинацией через Rel8
  error "getTweetReplies: not implemented yet"

-- | Получить список твитов постранично (корневые посты, не ответы).
--
-- Запрос:
--   rootTweetsQuery :: UserId -> Query TweetExpr
--   rootTweetsQuery currentUserId = do
--     tweet <- each tweetSchema
--     where_ $ isNull (tweetReplyTo tweet)  -- только корневые посты
--     where_ $ not_ (tweetIsPrivate tweet) ||. tweetAuthorId tweet ==. lit currentUserId
--     pure tweet
--
-- Затем примени пагинацию и сортировку:
--   orderBy (desc tweetCreatedAt) $ limit lim $ offset off $ rootTweetsQuery ...
getTweetsPaginated :: Hasql.Connection -> UserId -> Int64 -> Int64 -> IO [Tweet]
getTweetsPaginated _conn _currentUserId _lim _off = do
  -- TODO: Реализуй постраничное получение твитов через Rel8
  error "getTweetsPaginated: not implemented yet"

-- | Подсчитать общее количество корневых твитов (для пагинации).
--
-- В Rel8 COUNT:
--   countQuery :: UserId -> Query (Expr Int64)
--   countQuery currentUserId = countRows $ rootTweetsQuery currentUserId
--
-- Затем:
--   result <- Session.run (Session.statement () (select (countQuery uid))) conn
--   case result of
--     Right [n] -> pure n
--     _         -> pure 0
countTweets :: Hasql.Connection -> UserId -> IO Int64
countTweets _conn _currentUserId = do
  -- TODO: Реализуй подсчёт твитов через Rel8
  error "countTweets: not implemented yet"

-- | Подсчитать количество ответов на твит (для пагинации).
--
--   countRepliesQuery :: TweetId -> UserId -> Query (Expr Int64)
--   countRepliesQuery parentId currentUserId =
--     countRows $ repliesQuery parentId currentUserId
countReplies :: Hasql.Connection -> TweetId -> UserId -> IO Int64
countReplies _conn _tweetId _currentUserId = do
  -- TODO: Реализуй подсчёт ответов через Rel8
  error "countReplies: not implemented yet"
