module Twitter where

import Control.Applicative (Const (Const, getConst))
import Data.Foldable (traverse_)
import Data.Functor.Identity (Identity (Identity, runIdentity))
import Data.HashMap.Lazy (HashMap, elems)
import qualified Data.HashMap.Lazy as HashMap
import Data.HashSet (HashSet)
import qualified Data.HashSet as HashSet
import Data.Hashable (Hashable)
import Data.List (foldl1', nub)
import Data.Maybe
import Data.Set (Set)
import qualified Data.Set as Set

-- | ============================================================
--  _            _ _   _
-- | |___      _(_| |_| |_ ___ _ __
-- | __\ \ /\ / | | __| __/ _ | '__|
-- | |_ \ V  V /| | |_| ||  __| |
--  \__| \_/\_/ |_|\__|\__\___|_|
-- ============================================================

-- | Type alias for a user name.
-- | Used to identify tweet authors and mentioned users.
newtype UserName = UserName String
  deriving stock (Eq, Ord, Show)
  deriving newtype (Hashable)

-- | User profile: display name and bio.
data User = User
  { name :: UserName,
    bio :: String
  }
  deriving stock (Eq, Show)

-- | Hashtag (e.g. #haskell).
newtype Tag = Tag String
  deriving stock (Eq, Show)
  deriving newtype (Hashable)

-- | Unique identifier for a tweet.
newtype TweetId = TweetId Int
  deriving stock (Eq, Show, Ord)
  deriving newtype (Hashable)

data Tweet = Tweet
  { author :: UserName,
    text :: String,
    tags :: [Tag],
    mentions :: [UserName],
    replyTo :: Maybe TweetId
  }
  deriving stock (Eq, Show)

toTag :: String -> Maybe Tag
toTag ('#' : xs) = Just $ Tag xs
toTag _ = Nothing

toMention :: String -> Maybe UserName
toMention ('@' : xs) = Just $ UserName xs
toMention _ = Nothing

addFirstItem :: a -> ([a], [b]) -> ([a], [b])
addFirstItem x (as, bs) = (x : as, bs)

addSecondItem :: b -> ([a], [b]) -> ([a], [b])
addSecondItem x (as, bs) = (as, x : bs)

partitionMaybe :: (a -> Maybe b) -> [a] -> ([a], [b])
partitionMaybe _ [] = ([], [])
partitionMaybe f (x : xs) = case f x of
  Nothing -> addFirstItem x $ partitionMaybe f xs
  Just q -> addSecondItem q $ partitionMaybe f xs

-- | Parse the input string into a single Tweet.
--
-- First argument is the author of the tweet.
-- Second argument is the optional parent tweet id if this is a reply.
-- You must extract: text (String), tags (all #hashtags as Tag), mentions (all @handles as UserName).
--
-- Example: parseTweet "alice" Nothing "Hello world #haskell @bob"
--   => Just (Tweet { author = UserName "alice", text = "Hello world", tags = fromList [Tag "haskell"], mentions = fromList [UserName "bob"] })
parseTweet :: UserName -> Maybe TweetId -> String -> Tweet
parseTweet a p t = Tweet {author = a, text = filteredText, tags = nub foundTags, mentions = nub foundMentions, replyTo = p}
  where
    w1 = words t
    (w2, foundTags) = partitionMaybe toTag w1
    (w3, foundMentions) = partitionMaybe toMention w2
    filteredText = unwords w3

-- | In-memory state of Twitter: all registered users and all tweets. Structure should allow efficient search (e.g. by user, by tag).
-- Hint: Use data structures from containers or unordered-containers.
data Twitter = Twitter
  { users :: HashMap UserName User,
    allTweets :: HashMap TweetId Tweet,
    byAuthor :: HashMap UserName (Set TweetId),
    byTag :: HashMap Tag (Set TweetId),
    byMention :: HashMap UserName (Set TweetId),
    replies :: HashMap TweetId [TweetId],
    nextId :: TweetId
  }
  deriving stock (Show)

-- | Initial empty Twitter state
emptyTwitter :: Twitter
emptyTwitter =
  Twitter
    { users = HashMap.empty,
      allTweets = HashMap.empty,
      byAuthor = HashMap.empty,
      byTag = HashMap.empty,
      byMention = HashMap.empty,
      replies = HashMap.empty,
      nextId = TweetId 0
    }

-- | Response of a Twitter operation: result value and updated state.
data TweeterResponse a = TweeterResponse a Twitter

-- | Add the given tweet to the current Twitter state and return the new state.
-- Generate unique id for the tweet. Return the id.
sendTweet :: Tweet -> Twitter -> TweeterResponse TweetId
sendTweet tweet twitter = TweeterResponse tweetId updatedTwitter
  where
    TweetId i = nextId twitter
    tweetId = TweetId i
    nextTweetId = TweetId (i + 1)
    updAllTweets = HashMap.insert tweetId tweet (allTweets twitter)
    single = Set.singleton tweetId
    updByAuthor = HashMap.insertWith Set.union (author tweet) single (byAuthor twitter)
    updByTag =
      foldl'
        (\acc tag -> HashMap.insertWith Set.union tag single acc)
        (byTag twitter)
        (tags tweet)
    updByMention =
      foldl'
        (\acc mention -> HashMap.insertWith Set.union mention single acc)
        (byMention twitter)
        (mentions tweet)
    updReplies = case replyTo tweet of
      Nothing -> replies twitter
      Just parentId -> HashMap.insertWith (++) parentId [tweetId] $ replies twitter
    updatedTwitter =
      Twitter
        { users = users twitter,
          allTweets = updAllTweets,
          byAuthor = updByAuthor,
          byTag = updByTag,
          byMention = updByMention,
          replies = updReplies,
          nextId = nextTweetId
        }

-- insertByTag :: Tag -> HashMap (UserName, Tag) [Tweet] -> HashMap (UserName, Tag) [Tweet]
-- insertByTag tag = HashMap.insertWith (++) (author tweet, tag) [tweet]
-- updatedTweets = foldr insertByTag (tweets twitter) (tags tweet)
-- updatedTwitter =
--   Twitter
--     { users = users twitter,
--       tweets = updatedTweets,
--       nextId = tweetId + 1
--     }

-- | Register the given user in the current Twitter state and return the new state.
-- The user must be findable later (e.g. by searchUsers). Adding the same user again is idempotent.
newUser :: User -> Twitter -> TweeterResponse ()
newUser user twitter = TweeterResponse () updatedTwitter
  where
    updatedUsers = HashMap.insert (name user) user (users twitter)
    updatedTwitter = twitter {users = updatedUsers}

-- | Find user in the given Twitter state that matches the given UserName.
--
-- Match by exact equality. Return not more than one user.
searchUsers :: UserName -> Twitter -> Maybe User
searchUsers username twitter = HashMap.lookup username (users twitter)

nonEmpty :: [a] -> Maybe [a]
nonEmpty [] = Nothing
nonEmpty xs = Just xs

-- | Find all tweets in the given Twitter state that satisfy the filters.
--
-- Filters (all must hold when present):
--   - Tags: the tweet must contain every tag in the first argument (all of them present).
--   - Author: if the second argument is Just u, the tweet's author must be u; Nothing means no filter.
--   - Mentions: if the third argument is non-empty, the tweet must mention every listed UserName (all of them).
--
-- Example: searchTweets [Tag "haskell"] (Just (UserName "alice")) [] state => all tweets by alice that have tag #haskell.
-- Example: searchTweets [] Nothing [UserName "bob"] state => all tweets that mention bob.
searchTweets :: [Tag] -> Maybe UserName -> [UserName] -> Twitter -> [Tweet]
searchTweets [] Nothing [] twitter = elems $ allTweets twitter
searchTweets filterTags filterAuthor filterMentions twitter =
  mapMaybe (\tweetId -> HashMap.lookup tweetId $ allTweets twitter) (Set.toList filteredIds)
  where
    tagSet = do
      tgs <- nonEmpty filterTags
      sets <- traverse (\tag -> HashMap.lookup tag (byTag twitter)) tgs
      pure $ foldl1' Set.intersection sets
    authorSet = do
      a <- filterAuthor
      HashMap.lookup a (byAuthor twitter)
    mentionSet = do
      mnts <- nonEmpty filterMentions
      sets <- traverse (\mnt -> HashMap.lookup mnt (byMention twitter)) mnts
      pure $ foldl1' Set.intersection sets
    filteredIds = case catMaybes [tagSet, authorSet, mentionSet] of
      [] -> Set.empty
      (x : xs) -> foldl' Set.intersection x xs

-- | Parametrized data structure for thread. Contains original tweet, all replies, replies of replies and so on.
-- Parametrized by the type of the objects in that thread (Tweet as in example above).
data Thread a = Thread
  { value :: a,
    childs :: [Thread a]
  }
  deriving stock (Eq, Show)

-- | Build a reply thread for the given tweet (root); structure should reflect reply hierarchy.
fetchThread :: TweetId -> Twitter -> Thread Tweet
fetchThread tweetId twitter = case HashMap.lookup tweetId (allTweets twitter) of
  Nothing -> error "No such tweet found"
  Just t ->
    Thread
      { value = t,
        childs = map (`fetchThread` twitter) (HashMap.lookupDefault [] tweetId (replies twitter))
      }

-- | Foldable: reduce thread to a single value.
-- Order of elements is up to you.
instance Foldable Thread where
  foldMap f (Thread v cs) = f v <> foldMap (foldMap f) cs

-- | Functor: apply a function to every element, keeping the thread shape.
instance Functor Thread where
  fmap f (Thread v cs) = Thread (f v) (fmap f <$> cs)

-- | Traversable: run an effect (e.g. censorship) on each element and reassemble the thread in the
-- same shape as the input.
instance Traversable Thread where
  traverse f (Thread v cs) = Thread <$> f v <*> traverse (traverse f) cs

-- | Validated e a: like Either, but useful in case you want to collect all errors, not stop at the first.
-- So combine all errors by applying Semigroup operation inside the Invalid constructor.
-- Example: two fields, first fails with [ErrorA], second with [ErrorB] => Invalid [ErrorA, ErrorB]. With Either it would be Left ErrorA only.
data Validated e a = Valid a | Invalid e
  deriving stock (Eq, Show)

-- | Functor: apply a function to the value inside Valid
instance Functor (Validated e) where
  fmap f v = case v of
    Invalid e -> Invalid e
    Valid a -> Valid $ f a

-- | Applicative: Invalid sides contribute errors (combined with <>);
instance (Semigroup e) => Applicative (Validated e) where
  pure = Valid
  liftA2 f vala valb = case (vala, valb) of
    (Valid a, Valid b) -> Valid (f a b)
    (Invalid e, Valid _) -> Invalid e
    (Valid _, Invalid e) -> Invalid e
    (Invalid ea, Invalid eb) -> Invalid (ea <> eb)

-- | Small exercise before you begin the French government simulator:
-- Define foldMap and fmap using only traverse.
type Traverse t = forall f a b. (Applicative f) => (a -> f b) -> t a -> f (t b)

foldMapViaTraverse :: (Monoid m) => Traverse t -> (a -> m) -> t a -> m
foldMapViaTraverse traverse' f ta = getConst $ traverse' (Const . f) ta

fmapViaTraverse :: Traverse t -> (a -> b) -> t a -> t b
fmapViaTraverse traverse' f ta = runIdentity $ traverse' (Identity . f) ta

-- | Banned UserNames and Tags.
-- Banning is the most common operation, so it should be efficient!!
data BanList = BanList
  { bannedUsers :: HashSet UserName,
    bannedTags :: HashSet Tag
  }
  deriving stock (Eq, Show)

-- | Empty ban list (no banned users or tags).
emptyBanList :: BanList
emptyBanList =
  BanList
    { bannedUsers = HashSet.empty,
      bannedTags = HashSet.empty
    }

-- | Add the given UserName to the ban list; return a new BanList that includes this user.
banUser :: UserName -> BanList -> BanList
banUser user banlist = banlist {bannedUsers = HashSet.insert user (bannedUsers banlist)}

-- | Add the given Tag to the ban list; return a new BanList that includes this tag.
banTag :: Tag -> BanList -> BanList
banTag tag banlist = banlist {bannedTags = HashSet.insert tag (bannedTags banlist)}

-- | Reason why an entity was censored: author is banned, or a tag is banned, or a mentioned user is banned.
data Reason = BannedAuthor | BannedTag | BannedMention
  deriving stock (Eq, Show)

-- | Censor a Tweet: check (1) author, (2) tags, (3) mentions against the BanList.
-- Return the same Tweet unchanged in Valid.
censorship :: Tweet -> BanList -> Validated [Reason] Tweet
censorship tweet banlist = result
  where
    authorBanned =
      if HashSet.member (author tweet) (bannedUsers banlist)
        then Invalid [BannedAuthor]
        else Valid ()
    tagsBanned =
      traverse_
        (\tag -> if HashSet.member tag (bannedTags banlist) then Invalid [BannedTag] else Valid ())
        (tags tweet)
    mentionsBanned =
      traverse_
        (\user -> if HashSet.member user (bannedUsers banlist) then Invalid [BannedMention] else Valid ())
        (mentions tweet)
    result = tweet <$ authorBanned <* tagsBanned <* mentionsBanned

-- | Run censorship on every element of the Thread tree. Collect all failures; do not stop at the first.
-- What would have happened if we had used Either instead of Validated?
censorThread :: Thread Tweet -> BanList -> Validated [Reason] (Thread Tweet)
censorThread thread banlist = traverse (`censorship` banlist) thread

-- | In this assignment, imagine a “dead internet” where most comments are written by bots.
-- The goal is to simulate human-like recommendation choices. `recomCandidates` generates
-- possible threads from a given thread using a function `a -> [b]` to produce alternatives.
recomCandidates :: Thread a -> (a -> [b]) -> [Thread b]
recomCandidates thread f = traverse f thread
