# Spelling Bee Solver

A command-line tool to solve the [NYT Spelling Bee](https://www.nytimes.com/puzzles/spelling-bee) puzzle, written in Haskell.

## What is Spelling Bee?

Spelling Bee is a word puzzle where you're given 7 letters arranged in a honeycomb pattern. One letter is in the center. Your goal is to find words that:

- Are at least **4 letters** long
- Use **only** the 7 given letters (letters can be reused)
- **Must include** the center letter

A **pangram** is a word that uses all 7 letters at least once.

### Scoring

| Word Type | Points |
|-----------|--------|
| 4-letter word | 1 point |
| 5+ letter word | 1 point per letter |
| Pangram bonus | +7 points |

## Installation

### Prerequisites

- GHC (Glasgow Haskell Compiler) 9.4+
- Cabal 3.0+

You can install these via [ghcup](https://www.haskell.org/ghcup/):

```bash
curl --proto '=https' --tlsv1.2 -sSf https://get-ghcup.haskell.org | sh
ghcup install ghc
ghcup install cabal
```

### Building

```bash
git clone <repository-url>
cd spellbee
cabal build
```

## Usage

```bash
cabal run spellbee -- <6-outer-letters> <center-letter> [OPTIONS]
```

### Arguments

| Argument | Description |
|----------|-------------|
| `<6-outer-letters>` | The 6 letters around the outside of the honeycomb |
| `<center-letter>` | The required center letter (must appear in every word) |

### Options

| Option | Description |
|--------|-------------|
| `--length N` | Show only words of length N (can be repeated) |
| `--include-obscure` | Include obscure words from extended dictionary |

### Examples

**Find common words (default):**
```bash
cabal run spellbee -- ARTINS E
```

**Include obscure words:**
```bash
cabal run spellbee -- ARTINS E --include-obscure
```

**Find only 4-letter words:**
```bash
cabal run spellbee -- ARTINS E --length 4
```

**Find 4-letter and 7-letter words:**
```bash
cabal run spellbee -- ARTINS E --length 4 --length 7
```

### Sample Output (Common Words Only)

```
Spelling Bee Solver
Outer letters: artins | Center: e
All letters: eartins
Mode: Common words only
--------------------------------------------------

★ PANGRAMS (3):
  interstate
  resistant
  trainers

Words by length (99 total):

── 4-letter words (32 words, 32 pts) ──
  site (1 pts)
  area (1 pts)
  rate (1 pts)
  ...

── 7-letter words (12 words, 84 pts) ──
  eastern (7 pts)
  entries (7 pts)
  ...

--------------------------------------------------
Total possible score: 467 points
```

### Sample Output (With Obscure Words)

```
Spelling Bee Solver
Outer letters: artins | Center: e
All letters: eartins
Mode: Including obscure words
--------------------------------------------------

★ PANGRAMS - Common (3):
  interstate
  resistant
  trainers

★ PANGRAMS - Obscure (117):
  transessentiate
  assassinatress
  ...

═══ COMMON WORDS (99 total) ═══

── 4-letter words (32 words, 32 pts) ──
  ...

═══ OBSCURE WORDS (1789 total) ═══

── 4-letter words (125 words, 125 pts) ──
  ...

--------------------------------------------------
Total possible score: 13377 points
  Common words: 461 pts
  Obscure words: 12916 pts
```

## Project Structure

```
spellbee/
├── app/
│   └── Main.hs           # CLI and IO operations
├── src/
│   ├── Candidate.hs      # Abstract word type (≥4 chars guaranteed)
│   └── Solver.hs         # Pure solving logic
├── data/
│   ├── words.txt         # Extended dictionary (~370k words)
│   └── common-words.txt  # Common words dictionary (~10k words)
├── spellbee.cabal        # Build configuration
└── README.md
```

### Module Overview

| Module | Purpose |
|--------|---------|
| `Candidate` | Encapsulates valid dictionary words with a minimum length guarantee |
| `Solver` | Pure functions for puzzle solving, scoring, and result grouping |
| `Main` | Command-line interface and file I/O |

## Dictionaries

The solver uses two dictionary files:

| File | Words | Description |
|------|-------|-------------|
| `data/common-words.txt` | ~10,000 | Common English words (default) |
| `data/words.txt` | ~370,000 | Extended dictionary with obscure words |

By default, only common words are shown. Use `--include-obscure` to see all words, with obscure ones clearly marked.

## License

MIT
