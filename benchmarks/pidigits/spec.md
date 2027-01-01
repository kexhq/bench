# pidigits

The first `count` digits of pi, from Gibbons' unbounded spigot: a test of
arbitrary-precision integer arithmetic on numbers that grow to thousands of
digits. Every language uses the integers it ships with (BEAM integers,
Ruby's `Integer`, Python's `int`, JavaScript's `BigInt`, Haskell's `Integer`)
and no library, except Rust, which ships none and uses the `num-bigint` crate.
C ships none either, so it has no entry.

## Input

One argument, `count`. The suite's value is in `tools/suite.kex`.

## Kernel

Start with `k = 0`, `acc = 0`, `den = 1`, `num = 1`. Until `count` digits
are found:

1. `k = k + 1`; `odd = 2k + 1`; `acc = (acc + 2·num) · odd`;
   `den = den · odd`; `num = num · k`.
2. If `num > acc`, go to 1.
3. `digit = (3·num + acc) div den`. If `(4·num + acc) div den` differs, go
   to 1.
4. Record `digit`; `acc = (acc − den·digit) · 10`; `num = num · 10`.

Print the last ten digits as one string, then the sum of all the digits.
The digits were checked against `bc`'s value of 4·atan(1).

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
