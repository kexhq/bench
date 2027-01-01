-- A tree-walking interpreter: a data type for the syntax tree, and `case`.
module Main (main) where

import qualified Control.Exception as Exception
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)

data Expression
  = Number !Int
  | Variable !String
  | Add !Expression !Expression
  | Subtract !Expression !Expression
  | Remainder !Expression !Expression
  | Less !Expression !Expression
  | If !Expression !Expression !Expression
  | Call !String ![Expression]

data Definition = Definition
  { parameters :: ![String]
  , body :: !Expression
  }

type Program = Map String Definition

type Environment = Map String Int

evaluate :: Program -> Environment -> Expression -> Int
evaluate program environment = go
  where
    go expression = case expression of
      Number value -> value
      Variable name -> environment Map.! name
      Add a b -> go a + go b
      Subtract a b -> go a - go b
      Remainder a b -> go a `rem` go b
      Less a b -> if go a < go b then 1 else 0
      If condition yes no -> if go condition /= 0 then go yes else go no
      Call name arguments ->
        let definition = program Map.! name
         in evaluate program (Map.fromList (zip (parameters definition) (map go arguments))) (body definition)

programs :: Program
programs =
  Map.fromList
    [ ( "fib"
      , Definition ["n"] $
          If
            (Less (Variable "n") (Number 2))
            (Variable "n")
            ( Add
                (Call "fib" [Subtract (Variable "n") (Number 1)])
                (Call "fib" [Subtract (Variable "n") (Number 2)])
            )
      )
    , ( "gcd"
      , Definition ["a", "b"] $
          If
            (Variable "b")
            (Call "gcd" [Variable "b", Remainder (Variable "a") (Variable "b")])
            (Variable "a")
      )
    ]

data Results = Results !Int !Int

kernel :: Program -> Int -> Results
kernel program n = Results fib divisors
  where
    run = evaluate program Map.empty
    fib = run (Call "fib" [Number n])
    divisors = foldl' (\s i -> s + run (Call "gcd" [Number i, Number 360360])) 0 [1 .. 1000 * n]

-- One run, from an argument read in IO, so that GHC cannot share the
-- warmup's result with the timed run.
timed :: Int -> IO (Results, Integer)
timed argument = do
  n <- Exception.evaluate argument
  started <- getMonotonicTimeNSec
  results <- Exception.evaluate (kernel programs n)
  finished <- getMonotonicTimeNSec
  pure (results, toInteger (finished - started))

main :: IO ()
main = do
  args <- getArgs
  let n = case args of
        a : _ -> read a
        [] -> 26
  _ <- timed n
  (Results fib divisors, elapsed) <- timed n
  print fib
  print divisors
  putStrLn ("bench kernel_ns=" ++ show elapsed)
