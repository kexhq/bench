-- Starts, greets, and stops: what starting a native program costs.
module Main (main) where

import System.Environment (getArgs)

main :: IO ()
main = do
  args <- getArgs
  putStrLn ("hello " ++ case args of name : _ -> name; [] -> "world")
  putStrLn "bench kernel_ns=0"
