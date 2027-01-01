{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE OverloadedStrings #-}

-- Builds a text line by line, then takes it apart again.
module Main (main) where

import Control.Exception (evaluate)
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.Read as T
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)

data Results = Results !Int !Int !Int

kernel :: Int -> Results
kernel count = Results (T.length text) total named
  where
    text = T.intercalate "\n" (map line [0 .. count - 1])
    line i = T.concat ["item-", shown i, ":", shown (i * i `rem` 1000)]
    shown = T.pack . show
    (total, named) = foldl' add (0, 0) (map (T.splitOn ":") (T.splitOn "\n" text))

    add :: (Int, Int) -> [Text] -> (Int, Int)
    add (!sum', !found) fields = case fields of
      [name, number] ->
        let !s = sum' + either (const 0) fst (T.decimal number)
            !f = if "99" `T.isInfixOf` name then found + 1 else found
         in (s, f)
      _ -> (sum', found)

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
        [] -> 300000
  _ <- timed count
  (Results size total named, elapsed) <- timed count
  mapM_ print [size, total, named]
  putStrLn ("bench kernel_ns=" ++ show elapsed)
