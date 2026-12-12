# binary-trees

Allocates and walks many short-lived binary trees: a test of allocation and
garbage collection. The algorithm is the Computer Language Benchmarks
Game's, with its output.

## Input

One argument, `n`, the maximum depth. The suite's value is in `tools/suite.kex`.

## Algorithm

A tree of depth 0 is a single node without children. A tree of depth `d`
is a node whose two children are trees of depth `d - 1`. Trees are built
top-down, fully, before they are checked.

`check(tree)` counts the tree's nodes: `1` for a node without children,
`1 + check(left) + check(right)` otherwise.

With `maxDepth = max(6, n)`:

1. Build a tree of depth `maxDepth + 1`, check it, and print
   `stretch tree of depth <maxDepth + 1>\t check: <check>`.
2. Build a tree of depth `maxDepth` and keep it (the long-lived tree).
3. For `d = 4, 6, 8, ...` up to `maxDepth`: build and check
   `iterations = 2^(maxDepth - d + 4)` trees of depth `d`, one at a time,
   summing their checks, and print `<iterations>\t trees of depth <d>\t check: <sum>`.
4. Check the long-lived tree and print
   `long lived tree of depth <maxDepth>\t check: <check>`.

## Kernel

Steps 1 to 4. The program runs them once untimed (the warmup, with its
output discarded), then once timed, prints the timed run's output, then
`bench kernel_ns=<nanoseconds>` from the language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
