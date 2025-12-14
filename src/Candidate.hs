module Candidate
    ( Candidate       -- Export type, but NOT constructor
    , mkCandidate     -- Smart constructor
    , getWord         -- Accessor
    ) where

-- | A Candidate is a word that could potentially be a Spelling Bee answer.
--   Invariant: Always has at least 4 characters.
--
--   The constructor is not exported, so the only way to create a Candidate
--   is through 'mkCandidate', which enforces the invariant.
newtype Candidate = Candidate String
    deriving (Show, Eq)

-- | Smart constructor: creates a Candidate only if the word has >= 4 characters.
--   Returns Nothing for words that are too short.
mkCandidate :: String -> Maybe Candidate
mkCandidate s
    | length s >= 4 = Just (Candidate s)
    | otherwise     = Nothing

-- | Extract the underlying word from a Candidate.
getWord :: Candidate -> String
getWord (Candidate s) = s
