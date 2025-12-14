module Main where

import Candidate (Candidate, mkCandidate)
import Solver (Puzzle(..), WordResult(..), solve, totalScore,
               filterByLengths, filterCommon, groupByLength,
               groupByCommon)

import Data.Char (toLower)
import Data.Maybe (mapMaybe)
import qualified Data.Set as Set
import System.Environment (getArgs)
import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)
import Text.Read (readMaybe)

-- | Configuration parsed from command line
data Config = Config
    { cfgPuzzle         :: Puzzle
    , cfgLengthFilters  :: [Int]
    , cfgIncludeObscure :: Bool
    } deriving (Show)

-- | Print usage information
usage :: IO ()
usage = do
    hPutStrLn stderr "Usage: spellbee <6-outer-letters> <center-letter> [OPTIONS]"
    hPutStrLn stderr ""
    hPutStrLn stderr "Options:"
    hPutStrLn stderr "  --length N        Show only words of length N (can be repeated)"
    hPutStrLn stderr "  --include-obscure Include obscure words from extended dictionary"
    hPutStrLn stderr ""
    hPutStrLn stderr "Examples:"
    hPutStrLn stderr "  spellbee PNGROM A"
    hPutStrLn stderr "    Find common words only, grouped by length"
    hPutStrLn stderr ""
    hPutStrLn stderr "  spellbee PNGROM A --include-obscure"
    hPutStrLn stderr "    Include obscure words (marked with [obscure])"
    hPutStrLn stderr ""
    hPutStrLn stderr "  spellbee PNGROM A --length 4 --length 7"
    hPutStrLn stderr "    Find only 4-letter and 7-letter words"

-- | Parse command-line arguments
parseArgs :: [String] -> Maybe Config
parseArgs args = do
    let (flags, positional) = partitionArgs args
    -- Parse positional args
    case positional of
        [outer, [center]] | length outer == 6 -> do
            lengths <- parseLengthFlags flags
            let includeObscure = "--include-obscure" `elem` flags
            Just Config
                { cfgPuzzle = Puzzle outer center
                , cfgLengthFilters = lengths
                , cfgIncludeObscure = includeObscure
                }
        _ -> Nothing

-- | Separate flags from positional arguments
partitionArgs :: [String] -> ([String], [String])
partitionArgs = go [] []
  where
    go flags pos [] = (reverse flags, reverse pos)
    go flags pos ("--include-obscure" : rest) =
        go ("--include-obscure" : flags) pos rest
    go flags pos ("--length" : n : rest) =
        go ("--length" : n : flags) pos rest
    go flags pos (arg : rest)
        | "--" `isPrefixOf'` arg = go (arg : flags) pos rest  -- unknown flag
        | otherwise = go flags (arg : pos) rest

    isPrefixOf' prefix str = take (length prefix) str == prefix

-- | Parse --length N flags from the flags list
parseLengthFlags :: [String] -> Maybe [Int]
parseLengthFlags [] = Just []
parseLengthFlags ("--include-obscure" : rest) = parseLengthFlags rest
parseLengthFlags ("--length" : n : rest) = do
    len <- readMaybe n
    lengths <- parseLengthFlags rest
    Just (len : lengths)
parseLengthFlags _ = Nothing

main :: IO ()
main = do
    args <- getArgs
    if "--help" `elem` args || "-h" `elem` args
        then usage'  -- Show help and exit successfully
        else case parseArgs args of
            Just config -> runSolver config
            Nothing -> usage >> exitFailure

-- | Print usage to stdout (for --help)
usage' :: IO ()
usage' = do
    putStrLn "spellbee - NYT Spelling Bee puzzle solver"
    putStrLn ""
    putStrLn "Usage: spellbee <6-outer-letters> <center-letter> [OPTIONS]"
    putStrLn ""
    putStrLn "Arguments:"
    putStrLn "  <6-outer-letters>   The 6 letters around the outside of the honeycomb"
    putStrLn "  <center-letter>     The required center letter"
    putStrLn ""
    putStrLn "Options:"
    putStrLn "  --length N          Show only words of length N (can be repeated)"
    putStrLn "  --include-obscure   Include obscure words from extended dictionary"
    putStrLn "  -h, --help          Show this help message"
    putStrLn ""
    putStrLn "Examples:"
    putStrLn "  spellbee ARTINS E"
    putStrLn "      Find common words only, grouped by length"
    putStrLn ""
    putStrLn "  spellbee ARTINS E --include-obscure"
    putStrLn "      Include obscure words (shown separately)"
    putStrLn ""
    putStrLn "  spellbee ARTINS E --length 4 --length 7"
    putStrLn "      Find only 4-letter and 7-letter words"

-- | Load common words as a Set for fast lookup
loadCommonWords :: FilePath -> IO (Set.Set String)
loadCommonWords path = do
    content <- readFile path
    let normalize = filter (/= '\r')
        words' = lines (normalize content)
    return $ Set.fromList (map (map toLower) words')

-- | Load dictionary from file, returning only valid Candidates.
--   Handles any line ending style (Unix, Windows, old Mac).
--   Filters out words with fewer than 4 characters.
loadDictionary :: FilePath -> IO [Candidate]
loadDictionary path = do
    content <- readFile path
    let normalize = filter (/= '\r')
        allWords = lines (normalize content)
        candidates = mapMaybe (mkCandidate . map toLower) allWords
    return candidates

-- | Run the solver and display results
runSolver :: Config -> IO ()
runSolver config = do
    -- Load common words set
    commonWords <- loadCommonWords "data/common-words.txt"

    -- Load dictionary based on mode
    candidates <- if cfgIncludeObscure config
        then loadDictionary "data/words.txt"           -- Full dictionary
        else loadDictionary "data/common-words.txt"    -- Common words only

    -- Solve and filter
    let puzzle = cfgPuzzle config
        allResults = solve puzzle commonWords candidates
        lengthFiltered = filterByLengths (cfgLengthFilters config) allResults
        -- In common-only mode, filter to common words
        -- In include-obscure mode, keep all but group them
        results = if cfgIncludeObscure config
            then lengthFiltered
            else filterCommon lengthFiltered

        center = toLower (centerLetter puzzle)
        outer = map toLower (outerLetters puzzle)

    -- Display header
    putStrLn "Spelling Bee Solver"
    putStrLn $ "Outer letters: " ++ outer ++ " | Center: " ++ [center]
    putStrLn $ "All letters: " ++ (center : outer)
    case cfgLengthFilters config of
        [] -> return ()
        ls -> putStrLn $ "Filtering to lengths: " ++ unwords (map show ls)
    if cfgIncludeObscure config
        then putStrLn "Mode: Including obscure words"
        else putStrLn "Mode: Common words only"
    putStrLn $ replicate 50 '-'
    putStrLn ""

    -- Show results based on mode
    if cfgIncludeObscure config
        then displayWithObscure results
        else displayCommonOnly results

-- | Display results in common-only mode
displayCommonOnly :: [WordResult] -> IO ()
displayCommonOnly results = do
    let pangrams = filter pangram results
        grouped = groupByLength results
        total = totalScore results

    -- Show pangrams
    if null pangrams
        then putStrLn "No pangrams found."
        else do
            putStrLn $ "★ PANGRAMS (" ++ show (length pangrams) ++ "):"
            mapM_ (putStrLn . ("  " ++) . word) pangrams
    putStrLn ""

    -- Show words grouped by length
    putStrLn $ "Words by length (" ++ show (length results) ++ " total):"
    putStrLn ""
    mapM_ displayGroup grouped

    putStrLn $ replicate 50 '-'
    putStrLn $ "Total possible score: " ++ show total ++ " points"

-- | Display results with obscure words shown separately
displayWithObscure :: [WordResult] -> IO ()
displayWithObscure results = do
    let (commonResults, obscureResults) = groupByCommon results
        commonPangrams = filter pangram commonResults
        obscurePangrams = filter pangram obscureResults
        commonGrouped = groupByLength commonResults
        obscureGrouped = groupByLength obscureResults
        total = totalScore results

    -- Show common pangrams
    if null commonPangrams
        then putStrLn "No common pangrams found."
        else do
            putStrLn $ "★ PANGRAMS - Common (" ++ show (length commonPangrams) ++ "):"
            mapM_ (putStrLn . ("  " ++) . word) commonPangrams
    putStrLn ""

    -- Show obscure pangrams
    if null obscurePangrams
        then putStrLn "No obscure pangrams found."
        else do
            putStrLn $ "★ PANGRAMS - Obscure (" ++ show (length obscurePangrams) ++ "):"
            mapM_ (putStrLn . ("  " ++) . word) obscurePangrams
    putStrLn ""

    -- Show common words grouped by length
    putStrLn $ "═══ COMMON WORDS (" ++ show (length commonResults) ++ " total) ═══"
    putStrLn ""
    mapM_ displayGroup commonGrouped

    -- Show obscure words grouped by length
    putStrLn $ "═══ OBSCURE WORDS (" ++ show (length obscureResults) ++ " total) ═══"
    putStrLn ""
    mapM_ displayGroupObscure obscureGrouped

    putStrLn $ replicate 50 '-'
    putStrLn $ "Total possible score: " ++ show total ++ " points"
    putStrLn $ "  Common words: " ++ show (totalScore commonResults) ++ " pts"
    putStrLn $ "  Obscure words: " ++ show (totalScore obscureResults) ++ " pts"

-- | Display a group of words with the same length
displayGroup :: (Int, [WordResult]) -> IO ()
displayGroup (len, words') = do
    let groupScore = totalScore words'
    putStrLn $ "── " ++ show len ++ "-letter words (" ++ show (length words')
             ++ " words, " ++ show groupScore ++ " pts) ──"
    mapM_ (putStrLn . ("  " ++) . formatResultSimple) words'
    putStrLn ""

-- | Display a group of obscure words
displayGroupObscure :: (Int, [WordResult]) -> IO ()
displayGroupObscure (len, words') = do
    let groupScore = totalScore words'
    putStrLn $ "── " ++ show len ++ "-letter words (" ++ show (length words')
             ++ " words, " ++ show groupScore ++ " pts) ──"
    mapM_ (putStrLn . ("  " ++) . formatResultSimple) words'
    putStrLn ""

-- | Format without the [obscure] tag (since we're already in a section)
formatResultSimple :: WordResult -> String
formatResultSimple wr
    | pangram wr = word wr ++ " (" ++ show (score wr) ++ " pts) ★ PANGRAM"
    | otherwise  = word wr ++ " (" ++ show (score wr) ++ " pts)"
