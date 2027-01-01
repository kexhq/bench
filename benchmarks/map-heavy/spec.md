# map-heavy

Insert, update, delete and look up on one large map with integer keys. Each
language uses its standard map: persistent maps on the BEAM (each change
answers a new map, the old one unchanged), and mutable hash tables changed
in place in Ruby (`Hash`), Python (`dict`), JavaScript (`Map`) and Rust
(`HashMap`). Haskell's is the persistent `IntMap`. C has no standard map: its
entry carries an open-addressing hash table.

## Input

One argument, `count`. The suite's value is in `tools/suite.kex`.

## Kernel

Starting from an empty map:

1. For `i` from 0 to `count − 1`: set key `(i · 7919) mod count` to `i`.
2. For `i` from 0 to `2·count − 1`: add `i mod 7` to the value under key
   `(i · 31) mod count`.
3. For `i` from 0 to `(count − 1) div 3`: delete key `3i`.
4. For `i` from 0 to `count − 1`: sum the value under key
   `(i · 13) mod count`, or 0 when it is absent.

Print the number of keys left, then the sum.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
