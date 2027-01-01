# regex-redux

Counts matches of nine patterns in a generated DNA-like sequence, then
replaces every match of a tenth: a test of each runtime's built-in regular
expressions, or the usual library where there is none (OTP's `re` on the BEAM, Ruby's Onigmo, Python's `re`,
JavaScript's engine, PCRE2 with its JIT in C, the `regex` crate in Rust).
Haskell ships none, so it has no entry. The patterns are the Benchmarks Game's regex-redux
variants.

## Input

One argument, `count`, the length of the sequence. The suite's value is in
`tools/suite.kex`. It is smaller than the Benchmarks Game's 5 MB, to keep a
daily session within its time budget.

## Sequence

Built before the kernel. Start with `seed = 42`; for each of `count`
letters, `seed = (seed · 3877 + 29573) mod 139968`, and the letter is
`"acgt"[seed · 4 div 139968]`.

## Kernel

1. For each pattern below, compile it and count its non-overlapping matches:

   ```
   agggtaaa|tttaccct
   [cgt]gggtaaa|tttaccc[acg]
   a[act]ggtaaa|tttacc[agt]t
   ag[act]gtaaa|tttac[agt]ct
   agg[act]taaa|ttta[agt]cct
   aggg[acg]aaa|ttt[cgt]ccct
   agggt[cgt]aa|tt[acg]accct
   agggta[cgt]a|t[acg]taccct
   agggtaa[cgt]|[acg]ttaccct
   ```

2. Replace every match of `a[cg]t|t[cg]a` with `<>`, and take the result's
   length.

Print each pattern and its count, then the length.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
