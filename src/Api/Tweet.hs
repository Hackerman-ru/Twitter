module Api.Tweet
  ( TweetAPI
  , tweetHandlers
  ) where

import Servant
import Api.Types
  ( CreateTweetRequest(..)
  , TweetResponse(..)
  , TweetWithRepliesResponse(..)
  , PaginatedTweetsResponse(..)
  , MessageResponse(..)
  )
import Auth.Types (AppEnv(..), AuthenticatedUser(..), AuthProtected)
import Db.Schema (TweetId(..), TweetT(..), Tweet, UserId(..))

-- ============================================================
-- Servant API Type (готово — не нужно менять)
-- ============================================================

-- | Tweet API definition (all endpoints require JWT auth via AuthProtected):
--   POST   /api/tweets          — create a new tweet
--   DELETE /api/tweets/:id      — delete own tweet
--   GET    /api/tweets/:id      — view tweet with paginated replies
--   GET    /api/tweets          — list tweets with pagination
--
-- AuthProtected автоматически проверяет JWT-токен и передаёт
-- AuthenticatedUser как первый аргумент в каждый хендлер.
type TweetAPI =
       "api" :> "tweets" :> AuthProtected
                         :> ReqBody '[JSON] CreateTweetRequest
                         :> Post '[JSON] TweetResponse
  :<|> "api" :> "tweets" :> AuthProtected
                         :> Capture "id" Int
                         :> Delete '[JSON] MessageResponse
  :<|> "api" :> "tweets" :> AuthProtected
                         :> Capture "id" Int
                         :> QueryParam "page" Int
                         :> QueryParam "per_page" Int
                         :> Get '[JSON] TweetWithRepliesResponse
  :<|> "api" :> "tweets" :> AuthProtected
                         :> QueryParam "page" Int
                         :> QueryParam "per_page" Int
                         :> Get '[JSON] PaginatedTweetsResponse

-- ============================================================
-- 🎓 ЗАДАНИЕ: Реализуй хендлеры для работы с твитами
-- ============================================================

-- | Объединённый хендлер для TweetAPI.
tweetHandlers :: AppEnv -> Server TweetAPI
tweetHandlers env =
       createTweetHandler env
  :<|> deleteTweetHandler env
  :<|> getTweetHandler env
  :<|> listTweetsHandler env

-- ============================================================
-- Вспомогательная функция (реализуй)
-- ============================================================

-- | Конвертировать Tweet из БД в TweetResponse для JSON.
--
-- tweetToResponse :: Tweet -> TweetResponse
-- tweetToResponse Tweet{..} = TweetResponse
--   { tweetRespId        = getTweetId tweetId
--   , tweetRespAuthorId  = getUserId tweetAuthorId
--   , tweetRespBody      = tweetBody
--   , tweetRespReplyTo   = getTweetId <$> tweetReplyTo
--   , tweetRespIsPrivate = tweetIsPrivate
--   , tweetRespCreatedAt = T.pack (show tweetCreatedAt)
--   }

-- ============================================================
-- Хендлеры
-- ============================================================

-- | POST /api/tweets — создать новый твит.
--
-- Благодаря AuthProtected, Servant уже проверил JWT-токен!
-- Первый аргумент (AuthenticatedUser) — это текущий пользователь.
--
-- Шаги:
--   1. user уже доступен (Servant проверил токен)
--   2. Извлечь body, reply_to, is_private из запроса
--   3. Если is_private = True и reply_to задан — вернуть 400
--      "Private tweets cannot be replies"
--   4. Если reply_to задан — проверить, что родительский твит существует
--      (Db.Tweet.findTweetById)
--   5. Создать твит (Db.Tweet.createTweet)
--   6. Вернуть TweetResponse
createTweetHandler :: AppEnv -> AuthenticatedUser -> CreateTweetRequest -> Handler TweetResponse
createTweetHandler _env _user _req = do
  -- TODO: Реализуй создание твита
  error "createTweetHandler: not implemented yet"

-- | DELETE /api/tweets/:id — удалить свой твит.
--
-- Шаги:
--   1. user уже доступен (Servant проверил токен)
--   2. Удалить твит (Db.Tweet.deleteTweet) — функция проверяет author_id
--   3. Если deleteTweet вернул False — вернуть 404 "Tweet not found or not yours"
--   4. Вернуть MessageResponse "Tweet deleted"
deleteTweetHandler :: AppEnv -> AuthenticatedUser -> Int -> Handler MessageResponse
deleteTweetHandler _env _user _tweetId = do
  -- TODO: Реализуй удаление твита
  error "deleteTweetHandler: not implemented yet"

-- | GET /api/tweets/:id — просмотр твита с ответами.
--
-- Шаги:
--   1. user уже доступен (Servant проверил токен)
--   2. Найти твит по ID (Db.Tweet.findTweetById)
--   3. Если не найден — 404
--   4. Если твит is_private и текущий пользователь не автор — 403
--   5. Вычислить пагинацию:
--        let page    = fromMaybe 1 mPage
--            perPage = fromMaybe 20 mPerPage
--            offset  = (page - 1) * perPage
--   6. Получить ответы (Db.Tweet.getTweetReplies) и общее количество (Db.Tweet.countReplies)
--   7. Вернуть TweetWithRepliesResponse
getTweetHandler :: AppEnv -> AuthenticatedUser -> Int -> Maybe Int -> Maybe Int -> Handler TweetWithRepliesResponse
getTweetHandler _env _user _tweetId _mPage _mPerPage = do
  -- TODO: Реализуй просмотр твита с ответами
  error "getTweetHandler: not implemented yet"

-- | GET /api/tweets — список твитов постранично.
--
-- Шаги:
--   1. user уже доступен (Servant проверил токен)
--   2. Вычислить пагинацию (page, perPage, offset)
--   3. Получить твиты (Db.Tweet.getTweetsPaginated) и общее количество (Db.Tweet.countTweets)
--   4. Конвертировать каждый Tweet в TweetResponse
--   5. Вернуть PaginatedTweetsResponse
listTweetsHandler :: AppEnv -> AuthenticatedUser -> Maybe Int -> Maybe Int -> Handler PaginatedTweetsResponse
listTweetsHandler _env _user _mPage _mPerPage = do
  -- TODO: Реализуй постраничный список твитов
  error "listTweetsHandler: not implemented yet"
