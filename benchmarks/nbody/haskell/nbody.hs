{-# LANGUAGE BangPatterns #-}

module Main (main) where

import Control.Exception (evaluate)
import Data.List (foldl', mapAccumL)
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)

data Body = Body
  { x, y, z, vx, vy, vz, mass :: !Double
  }

solarMass, daysPerYear :: Double
solarMass = 4 * pi * pi
daysPerYear = 365.24

body :: Double -> Double -> Double -> Double -> Double -> Double -> Double -> Body
body px py pz pvx pvy pvz m =
  Body px py pz (pvx * daysPerYear) (pvy * daysPerYear) (pvz * daysPerYear) (m * solarMass)

system :: [Body]
system =
  [ body 0 0 0 0 0 0 1
  , body 4.84143144246472090e+00 (-1.16032004402742839e+00) (-1.03622044471123109e-01)
      1.66007664274403694e-03 7.69901118419740425e-03 (-6.90460016972063023e-05)
      9.54791938424326609e-04
  , body 8.34336671824457987e+00 4.12479856412430479e+00 (-4.03523417114321381e-01)
      (-2.76742510726862411e-03) 4.99852801234917238e-03 2.30417297573763929e-05
      2.85885980666130812e-04
  , body 1.28943695621391310e+01 (-1.51111514016986312e+01) (-2.23307578892655734e-01)
      2.96460137564761618e-03 2.37847173959480950e-03 (-2.96589568540237556e-05)
      4.36624404335156298e-05
  , body 1.53796971148509165e+01 (-2.59193146099879641e+01) 1.79258772950371181e-01
      2.68067772490389322e-03 1.62824170038242295e-03 (-9.51592254519715870e-05)
      5.15138902046611451e-05
  ]

offsetMomentum :: [Body] -> [Body]
offsetMomentum bodies = case bodies of
  sun : rest ->
    sun {vx = 0 - px / solarMass, vy = 0 - py / solarMass, vz = 0 - pz / solarMass} : rest
  [] -> []
  where
    momentum f = foldl' (\p b -> p + f b * mass b) 0 bodies
    px = momentum vx
    py = momentum vy
    pz = momentum vz

energy :: [Body] -> Double
energy = go 0
  where
    go !e [] = e
    go !e (b : rest) =
      let kinetic = e + 0.5 * mass b * (vx b * vx b + vy b * vy b + vz b * vz b)
       in go (foldl' (\acc o -> acc - (mass b * mass o) / distance b o) kinetic rest) rest
    distance b o =
      let dx = x b - x o; dy = y b - y o; dz = z b - z o
       in sqrt (dx * dx + dy * dy + dz * dz)

-- Each body pulls every later one, in the order the spec fixes, then all move.
advance :: Double -> [Body] -> [Body]
advance dt = map move . pull
  where
    pull [] = []
    pull (a : rest) = let (a', rest') = mapAccumL interact a rest in a' : pull rest'
    interact a b =
      let dx = x a - x b; dy = y a - y b; dz = z a - z b
          d2 = dx * dx + dy * dy + dz * dz
          mag = dt / (d2 * sqrt d2)
       in ( a {vx = vx a - dx * mass b * mag, vy = vy a - dy * mass b * mag, vz = vz a - dz * mass b * mag}
          , b {vx = vx b + dx * mass a * mag, vy = vy b + dy * mass a * mag, vz = vz b + dz * mass a * mag}
          )
    move b = b {x = x b + dt * vx b, y = y b + dt * vy b, z = z b + dt * vz b}

-- Every body evaluated, so no step is left for later.
settled :: [Body] -> [Body]
settled bodies = foldr seq () bodies `seq` bodies

kernel :: Int -> (Integer, Integer)
kernel steps =
  let start = settled (offsetMomentum system)
      run 0 bodies = bodies
      run n bodies = run (n - 1 :: Int) (settled (advance 0.01 bodies))
      end = run steps start
   in (round (energy start * 1e9), round (energy end * 1e9))

-- One run, from a step count read in IO, so that GHC cannot share the
-- warmup's result with the timed run.
timed :: Int -> IO ((Integer, Integer), Integer)
timed steps = do
  n <- evaluate steps
  started <- getMonotonicTimeNSec
  energies@(before, after) <- evaluate (kernel n)
  _ <- evaluate before
  _ <- evaluate after
  finished <- getMonotonicTimeNSec
  pure (energies, toInteger (finished - started))

main :: IO ()
main = do
  args <- getArgs
  let steps = case args of
        a : _ -> read a
        [] -> 500000
  _ <- timed steps
  ((before, after), elapsed) <- timed steps
  print before
  print after
  putStrLn ("bench kernel_ns=" ++ show elapsed)
