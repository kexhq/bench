# parallel-map

Counts the primes below a limit, split into 64 parts worked on in parallel:
what each language gives people to put several cores on one piece of
CPU-bound work. The arithmetic is plain integer division, the same for
everyone, and little data moves, so the spread between languages is their
integer speed times how well they use the cores.

| Language | Parallel work |
|---|---|
| Kex | a `Task` per part |
| Erlang | a process per part |
| Elixir | a `Task` per part |
| Gleam | a process per part |
| Ruby | a `Ractor` per part |
| Python | a `ProcessPoolExecutor` |
| Node, Bun | a pool of workers (`worker_threads`, `Worker`), one per core |
| Rust | a scoped thread per part |

A pool whose workers are costly to start (Python's, Node's and Bun's) is
started before the kernel and reused, as a program that keeps one would.
BEAM processes, Ractors and Rust's threads are started inside it.

The ratios depend on how many cores the session's machine has, which its
result file records.

## Input

One argument, `limit`, a multiple of 64. The suite's value is in
`tools/suite.kex`.

## Kernel

1. Part `p`, for `p` from 0 to 63, covers the numbers from
   `p · (limit / 64)` up to but not including `(p + 1) · (limit / 64)`. The
   parts are unequal work: later ones hold larger numbers.
2. In each part, count the primes and sum them. `n` is prime when it is 2,
   or it is odd, at least 3, and no odd `d` from 3 with `d · d ≤ n` divides
   it; the test stops at the first divisor. No sieve, no table of primes.
3. Collect every part's count and sum, and add them up.

Print the number of primes, then their sum.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
