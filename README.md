# kexhq/bench

The source of <https://bench.kex.run>: how fast Kex is, against Erlang,
Elixir, Gleam, Ruby, Python, Node and Bun on the same programs, measured
every day, with C, Rust and Haskell as the native-code reference where they have an
entry.

Every number on the site compares runs made in the same session on the same
machine, interleaved round by round in a shuffled order, so a slow or noisy
machine moves every implementation alike and cancels out of the ratios.
[docs/design.md](docs/design.md) explains what is measured and why.

| where | what |
|-------|------|
| `benchmarks/<name>/` | `spec.md` (the algorithm), `expected.txt` (the output every entry must print), one entry per language |
| `control/` | a frozen Erlang program; its spread says whether a session's machine was quiet enough to trust |
| `tools/` | the driver, the statistics and the site generator, all Kex |
| `results/` | one JSON file per session, raw samples included: the only history |
| `site/` | the stylesheet and icon the generator copies |
| `.github/workflows/bench.yml` | the daily session, the pinned runtime versions, the Pages deploy |

## Running a session locally

You need a `kex` built from source (it reads its `src/stdlib` at run time),
plus `clang` (with GMP and PCRE2) for kex-native, and `erl`, `elixir`, `gleam`, `ruby`, `python3`, `node` and `bun` on the path.

```sh
KEX_HEAD=~/kex/cmake-build-release/kex BENCH_ROUNDS=3 kex tools/driver.kex
kex tools/report.kex          # writes _site/index.html from results/
open _site/index.html
```

`BENCH_ONLY=nbody` runs a single benchmark; `KEX_PREV` adds a second kex
build to compare against. The header of `tools/driver.kex` lists every
setting.

`KEX_HEAD` also builds the Kex entries for Kex's experimental JavaScript and
native backends, as `kex-js` and `kex-native`. An entry using something a
backend does not support yet is left out there, and joins once it does.

## Adding a benchmark

1. `benchmarks/<name>/spec.md`: what the program computes, precisely enough
   that every entry does the same work, and what it prints.
2. One entry per language, each idiomatic and standard-library only (for
   Gleam, the packages in `tools/gleam/gleam.toml`; for Rust, the crates in
   `tools/rust/Cargo.toml`). Each
   measures its own kernel after one untimed warmup run and prints
   `bench kernel_ns=<n>` as its last line.
3. `expected.txt`: the output every entry must print, from a real run.
4. Add it to `benchmarks` in `tools/suite.kex`.

A change to a benchmark changes what its history means: give it a new name
instead of editing one that has results.
