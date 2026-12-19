{-# LANGUAGE BangPatterns #-}

-- The spectral norm of the infinite matrix A, truncated to n×n, by the power
-- method: ten rounds of multiplying by AᵀA.
module Main (main) where

import Control.Exception (evaluate)
import Data.List (foldl')
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)
import Text.Printf (printf)

-- (i + j)(i + j + 1) is even, so the integer division is exact.
entry :: Int -> Int -> Double
entry i j = 1 / fromIntegral ((i + j) * (i + j + 1) `div` 2 + i + 1)

-- The product with a matrix given by its entries; each row's sum runs over j
-- in order, as the spec fixes.
multiply :: (Int -> Int -> Double) -> [Double] -> [Double]
multiply matrix u = settled [row i | i <- [0 .. length u - 1]]
  where
    row i = foldl' (\sum' (j, value) -> sum' + matrix i j * value) 0 (zip [0 ..] u)

timesAtA :: [Double] -> [Double]
timesAtA u = multiply (\i j -> entry j i) (multiply entry u)

dot :: [Double] -> [Double] -> Double
dot a b = foldl' (\sum' (p, q) -> sum' + p * q) 0 (zip a b)

-- Every element evaluated, so no row is left for later.
settled :: [Double] -> [Double]
settled values = foldl' (flip seq) () values `seq` values

kernel :: Int -> Double
kernel n = sqrt (dot u v / dot v v)
  where
    ones = replicate n 1
    (u, v) = foldl' step (ones, ones) [1 .. 10 :: Int]
    step (!current, _) _ = let half = timesAtA current in (timesAtA half, half)

-- One run, from a size read in IO, so that GHC cannot share the warmup's
-- result with the timed run.
timed :: Int -> IO (Double, Integer)
timed size = do
  n <- evaluate size
  started <- getMonotonicTimeNSec
  norm <- evaluate (kernel n)
  finished <- getMonotonicTimeNSec
  pure (norm, toInteger (finished - started))

main :: IO ()
main = do
  args <- getArgs
  let n = case args of
        a : _ -> read a
        [] -> 1000
  _ <- timed n
  (norm, elapsed) <- timed n
  printf "%.9f\n" norm
  putStrLn ("bench kernel_ns=" ++ show elapsed)
