-- Insert, update, delete and look up on one large map, each step a new map.
module Main (main) where

import Control.Exception (evaluate)
import qualified Data.IntMap.Strict as Map
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)

data Results = Results !Int !Int

kernel :: Int -> Results
kernel count = Results (Map.size pruned) total
  where
    inserted = foldl' (\m i -> Map.insert (i * 7919 `rem` count) i m) Map.empty [0 .. count - 1]
    updated = foldl' (\m i -> Map.adjust (+ i `rem` 7) (i * 31 `rem` count) m) inserted [0 .. 2 * count - 1]
    pruned = foldl' (\m i -> Map.delete (i * 3) m) updated [0 .. (count - 1) `quot` 3]
    total = foldl' (\s i -> s + Map.findWithDefault 0 (i * 13 `rem` count) pruned) 0 [0 .. count - 1]

-- One run, from a count read in IO, so that GHC cannot share the warmup's
-- result with the timed run.
timed :: Int -> IO (Results, Integer)
timed count = do
  n <- evaluate count
  started <- getMonotonicTimeNSec
  results <- evaluate (kernel n)
  finished <- getMonotonicTimeNSec
  pure (results, toInteger (finished - started))

main :: IO ()
main = do
  args <- getArgs
  let count = case args of
        a : _ -> read a
        [] -> 200000
  _ <- timed count
  (Results left total, elapsed) <- timed count
  print left
  print total
  putStrLn ("bench kernel_ns=" ++ show elapsed)
