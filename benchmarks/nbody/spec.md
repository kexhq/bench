# nbody

Simulates the Jovian planets orbiting the Sun: a test of floating-point
arithmetic. The algorithm and data are the Computer Language Benchmarks
Game's; the output is integers, so no language's float formatting matters.

## Input

One argument, `steps`. The suite's value is in `tools/suite.kex`.

## Data

`PI = 3.141592653589793`, `SOLAR_MASS = 4 * PI * PI`,
`DAYS_PER_YEAR = 365.24`. Five bodies, in this order, each with a position,
a velocity (multiplied by `DAYS_PER_YEAR`) and a mass (multiplied by
`SOLAR_MASS`):

| Body | x | y | z | vx | vy | vz | mass |
|---|---|---|---|---|---|---|---|
| Sun | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| Jupiter | 4.84143144246472090e+00 | -1.16032004402742839e+00 | -1.03622044471123109e-01 | 1.66007664274403694e-03 | 7.69901118419740425e-03 | -6.90460016972063023e-05 | 9.54791938424326609e-04 |
| Saturn | 8.34336671824457987e+00 | 4.12479856412430479e+00 | -4.03523417114321381e-01 | -2.76742510726862411e-03 | 4.99852801234917238e-03 | 2.30417297573763929e-05 | 2.85885980666130812e-04 |
| Uranus | 1.28943695621391310e+01 | -1.51111514016986312e+01 | -2.23307578892655734e-01 | 2.96460137564761618e-03 | 2.37847173959480950e-03 | -2.96589568540237556e-05 | 4.36624404335156298e-05 |
| Neptune | 1.53796971148509165e+01 | -2.59193146099879641e+01 | 1.79258772950371181e-01 | 2.68067772490389322e-03 | 1.62824170038242295e-03 | -9.51592254519715870e-05 | 5.15138902046611451e-05 |

## Algorithm

Every expression is evaluated left to right exactly as written, so that
every language computes bit-identical results.

1. **Offset momentum.** `px`, `py`, `pz` start at 0; for each body in order,
   `px = px + vx * mass` (likewise `py`, `pz`). Then the Sun's velocity is
   `vx = 0 - px / SOLAR_MASS` (likewise `vy`, `vz`).
2. **Energy.** `e = 0`; for each body `i` in order:
   `e = e + 0.5 * mass_i * (vx*vx + vy*vy + vz*vz)`, then for each later
   body `j`: `e = e - (mass_i * mass_j) / sqrt(dx*dx + dy*dy + dz*dz)` with
   `dx = x_i - x_j` (likewise `dy`, `dz`).
3. **Advance** by `dt = 0.01`, `steps` times. For each pair `i < j`, in the
   order (0,1), (0,2), ..., (0,4), (1,2), ..., (3,4):
   `d2 = dx*dx + dy*dy + dz*dz`, `mag = dt / (d2 * sqrt(d2))`,
   `vx_i = vx_i - dx * mass_j * mag`, `vx_j = vx_j + dx * mass_i * mag`
   (likewise `y`, `z`). Then for each body: `x = x + dt * vx` (likewise
   `y`, `z`).

Print `round(energy * 1e9)` before advancing and after, one per line, as
integers.

## Kernel

Steps 1 to 3 with both energies. The program runs them once untimed (the
warmup), then once timed, prints the timed run's output, then
`bench kernel_ns=<nanoseconds>` from the language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
