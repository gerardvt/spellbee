module Solver
    ( -- * Puzzle
      Puzzle(..)
    , allLetters
      -- * Results
    , WordResult(..)
    , solve
    , totalScore
      -- * Filtering and Grouping
    , filterByLengths
    , filterCommon
    , filterObscure
    , groupByLength
    , groupByCommon
      -- * Formatting
    , formatResult
    ) where

import Candidate (Candidate, getWord)
import Data.Char (toLower)
import Data.List (groupBy, sortBy, sortOn, partition)
import Data.Ord (Down(..), comparing)
import qualified Data.Set as Set

-- | A Spelling Bee puzzle: 6 outer letters + 1 center letter
data Puzzle = Puzzle
    { outerLetters :: [Char]   -- The 6 outer letters
    , centerLetter :: Char     -- The required center letter
    } deriving (Show, Eq)

-- | Get all 7 allowed letters from a puzzle
allLetters :: Puzzle -> [Char]
allLetters p = centerLetter p : outerLetters p

-- | Result for a single word
data WordResult = WordResult
    { word      :: String
    , score     :: Int
    , pangram   :: Bool
    , common    :: Bool    -- Is this word in the common words list?
    } deriving (Show, Eq)

-- | A valid Spelling Bee word must:
--   1. Be at least 4 letters long (guaranteed by Candidate)
--   2. Use only the 7 allowed letters
--   3. Contain the center (required) letter
--   Letters can be reused.
isValidCandidate :: Set.Set Char -> Char -> Candidate -> Bool
isValidCandidate allowedLetters center candidate =
    all (`Set.member` allowedLetters) w
    && center `elem` w
  where
    w = getWord candidate

-- | A pangram uses all 7 letters at least once
isPangram :: Set.Set Char -> String -> Bool
isPangram allowedLetters w =
    Set.fromList w == allowedLetters

-- | Score a word:
--   - 4-letter words: 1 point
--   - 5+ letter words: 1 point per letter
--   - Pangram bonus: +7 points
scoreWord :: Set.Set Char -> String -> Int
scoreWord allowedLetters w =
    baseScore + pangramBonus
  where
    baseScore = if length w == 4 then 1 else length w
    pangramBonus = if isPangram allowedLetters w then 7 else 0

-- | Find all valid words and their scores
--   The Set of common words is used to mark each result as common or obscure
solve :: Puzzle -> Set.Set String -> [Candidate] -> [WordResult]
solve puzzle commonWords candidates =
    sortBy (comparing (Down . score)) results
  where
    allowedLetters = Set.fromList (map toLower (allLetters puzzle))
    center = toLower (centerLetter puzzle)
    validCandidates = filter (isValidCandidate allowedLetters center) candidates
    results = map toResult validCandidates
    toResult c =
        let w = getWord c
        in WordResult
            { word = w
            , score = scoreWord allowedLetters w
            , pangram = isPangram allowedLetters w
            , common = Set.member w commonWords
            }

-- | Calculate total score
totalScore :: [WordResult] -> Int
totalScore = sum . map score

-- | Group results by word length
--   Returns list of (length, words of that length) sorted by length
groupByLength :: [WordResult] -> [(Int, [WordResult])]
groupByLength results =
    map (\grp -> (length (word (head grp)), grp))
    $ groupBy (\a b -> length (word a) == length (word b))
    $ sortOn (length . word) results

-- | Filter results to only include specified lengths
--   If the list is empty, return all results
filterByLengths :: [Int] -> [WordResult] -> [WordResult]
filterByLengths [] results = results
filterByLengths lengths results = filter (\r -> length (word r) `elem` lengths) results

-- | Filter to only common words
filterCommon :: [WordResult] -> [WordResult]
filterCommon = filter common

-- | Filter to only obscure words
filterObscure :: [WordResult] -> [WordResult]
filterObscure = filter (not . common)

-- | Group results into (common, obscure)
groupByCommon :: [WordResult] -> ([WordResult], [WordResult])
groupByCommon = partition common

-- | Format a word result for display
formatResult :: WordResult -> String
formatResult wr = word wr ++ " (" ++ show (score wr) ++ " pts)" ++ tags
  where
    tags = pangramTag ++ obscureTag
    pangramTag = if pangram wr then " ★ PANGRAM" else ""
    obscureTag = if not (common wr) then " [obscure]" else ""
