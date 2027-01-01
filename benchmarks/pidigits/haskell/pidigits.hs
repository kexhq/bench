{-# LANGUAGE BangPatterns #-}

-- The digits of pi from the unbounded spigot (Gibbons), on Integer.
module Main (main) where

import Control.Exception (evaluate)
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)

-- `found` collects digits newest first.
spigot :: Int -> Integer -> Integer -> Integer -> Integer -> [Int] -> [Int]
spigot 0 _ _ _ _ found = reverse found
spigot left k acc den num found
  | num' > acc' || digit /= (num' * 4 + acc') `quot` den' = spigot left k' acc' den' num' found
  | otherwise =
      let !d = fromInteger digit
       in spigot (left - 1) k' ((acc' - den' * digit) * 10) den' (num' * 10) (d : found)
  where
    !k' = k + 1
    !odd' = k' * 2 + 1
    !acc' = (acc + num * 2) * odd'
    !den' = den * odd'
    !num' = num * k'
    digit = (num' * 3 + acc') `quot` den'

-- One run, from a count read in IO, so that GHC cannot share the warmup's
-- result with the timed run. `spigot` has every digit before it answers.
timed :: Int -> IO ([Int], Integer)
timed count = do
  n <- evaluate count
  started <- getMonotonicTimeNSec
  digits <- evaluate (spigot n 0 0 1 1 [])
  finished <- getMonotonicTimeNSec
  pure (digits, toInteger (finished - started))

main :: IO ()
main = do
  args <- getArgs
  let count = case args of
        a : _ -> read a
        [] -> 5000
  _ <- timed count
  (digits, elapsed) <- timed count
  putStrLn (concatMap show (drop (count - 10) digits))
  print (sum digits)
  putStrLn ("bench kernel_ns=" ++ show elapsed)
