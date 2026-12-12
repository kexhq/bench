# fannkuch-redux

For every permutation of `0 … n−1`, repeatedly reverse the first `k + 1`
elements, where `k` is the first element, until 0 comes first, and count the
flips. A test of small integer sequences: the BEAM languages work on
immutable lists, the others on mutable arrays, each as its users would.
The Benchmarks Game's algorithm, so the results are its known values.

## Input

One argument, `n`. The suite's value is in `tools/suite.kex`.

## Kernel

Permutations are visited in the Benchmarks Game's order: start with
`perm1 = [0 … n−1]`, counters `count[0 … n−1] = 0` and `r = n`, then repeat:

1. While `r ≠ 1`: `count[r − 1] = r`, `r = r − 1`.
2. Flip a copy of `perm1` until its first element is 0, counting the flips.
   Track the most flips, and add the flips to the checksum for an
   even-numbered permutation (counting from 0) or subtract them for an odd
   one.
3. Advance: while true, if `r = n` stop; move `perm1[0]` to position `r`,
   shifting `perm1[1 … r]` left by one; `count[r] = count[r] − 1`; if
   `count[r] > 0` go on to the next permutation, else `r = r + 1`.

Print the checksum, then `Pfannkuchen(<n>) = <most flips>`.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
