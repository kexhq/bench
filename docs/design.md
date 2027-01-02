# bench.kex.run design

Status: the first version is built (2026-12-12). Items marked **Decision**
are settled; everything else is a proposal.

**Built so far:** the whole starting suite below, in all seven languages,
plus `pipeline`; the Erlang control; the driver (`tools/driver.kex`), the
statistics (`tools/stats.kex`), the site generator (`tools/report.kex`,
`tools/chart.kex`) and the daily workflow. Sessions measure kex@head and
kex@prev, and time compiling the suite's Kex entries (see "Compile time"
below). kex@anchor, counters (reductions, GC words), slick, bisect and the
per-page site come later. Where this document and the code
differ, the code is the current state and this document the plan.

bench.kex.run is a static site, rebuilt daily, that shows:

1. whether Kex got slower or faster, and which commit did it;
2. where Kex stands against Erlang, Elixir, Gleam, Ruby, Python, Node and Bun on
   the same programs, and how that is trending;
3. how far it is from code compiled ahead to native code: C, Rust and
   Haskell, the reference a native Kex backend has to match.

## Goals

- **Trustworthy.** A regression on the site is real; a missing regression is
  not hidden by noise. Every number can be traced to raw samples, the
  programs that produced them, and the exact runtime versions.
- **Fair.** Every language runs the same algorithm, written the way a fluent
  user of that language would write it, under the configuration its
  production users run. Anyone who disagrees can read the source and send a
  pull request.
- **Cheap to run.** One daily workflow, a static site, no database, no
  server.
- **Kex all the way.** The driver, the statistics and the site generator are
  Kex programs. No Python, JavaScript or TypeScript (see CLAUDE.md), including
  in the site: the graphs are SVG rendered when the site is built.

## Non-goals

- A leaderboard. The cross-language page answers "where are we?", not "which
  language wins?". Results are shown per benchmark, with no combined score.
- Benchmarking the tree-walk interpreter. The BEAM,
  JavaScript and native backends are measured.
- Micro-optimised entries. See "Fairness rules".

## Two products, two kinds of fairness

| | Regression tracking | Cross-language comparison |
|---|---|---|
| Question | Did Kex get slower? Which commit? | Where is Kex against other languages? |
| Compares | Kex to Kex | Kex to other runtimes |
| Must detect | changes of about 2% | rough standing, honestly |
| Fair means | identical conditions | comparable programs, documented settings |

They share the driver, the result files and the site, but the rules below
say which concern each rule serves.

## Measurement model: compare within one session, never across sessions

**Decision.** No machine is stable over months: GitHub-hosted runners land
on a different VM each run, and a dedicated server still changes with
kernel and firmware updates, temperature, hardware repairs and swaps. So
**every number the site shows comes from a comparison made inside one
session, on one machine, within about an hour.** Absolute times are
recorded and shown as context, never used to decide anything.

### Session

A session is one daily run on one machine. It measures several
**implementations** of every benchmark:

| Implementation | What it is | Used for |
|---|---|---|
| `kex@head` | main's HEAD | everything |
| `kex@prev` | the SHA of the previous session's `kex@head` | the daily regression check |
| `kex@anchor` | a fixed old release (e.g. v0.5.0) | the long-term trend |
| `kex-js`, `kex-native` | the Kex entries built by `kex@head` for its JavaScript and native backends | how far the experimental backends are |
| `erlang`, `elixir`, `gleam`, `ruby`, `python`, `node`, `bun` | the other languages | cross-language ratios |
| `c`, `rust`, `haskell` | native-code references, where a benchmark has their entry | the target for native Kex |
| `control` | a frozen Erlang program, never edited | machine health |

### Rounds and interleaving

A session runs `R` rounds (initially 15) after one discarded warmup round.
In each round every implementation of a benchmark runs once, in an order
shuffled per round, with a fixed seed recorded in the result file. Running
all of Ruby, then all of Node, would let thermal state and background drift
favour whoever goes first; interleaving spreads it over everyone.

Because the implementations of one round run seconds apart, they are
compared **per round** (paired), not as two independent pools of samples.

### Statistics

For two implementations A and B of one benchmark:

- per round `r`: `ratio_r = time(A, r) / time(B, r)`;
- the reported ratio is the median of `ratio_r` over the rounds;
- its 95% confidence interval is the distribution-free interval for a
  median: the order statistics `k` and `n + 1 - k` of the sorted ratios,
  with `k` from the binomial distribution (with 15 rounds, the 4th and
  12th). Unlike a bootstrap it needs no resampling and no seed, and the
  same samples always give the same interval.

**Regression rule.** `kex@head / kex@prev` is flagged when the lower bound of
its interval exceeds `1 + t` (a slowdown) or the upper bound is below
`1 - t` (a speed-up), where `t` is the benchmark's noise threshold. `t`
starts at 2% and is then set per benchmark from the spread of
`kex@anchor / kex@anchor`-style self-comparisons over the first weeks of data.
A flag on one day is "suspected"; it becomes "confirmed" when the bisect job
reproduces it (see "Workflow").

**Trend.** The long-term chart plots `kex@head / kex@anchor` per session.
Each point is self-contained, so errors do not accumulate the way a chain of
day-to-day ratios would. When the anchor has to change (an old release stops
building on a current OTP), one session measures both the old and the new
anchor, and that overlap splices the series; the site marks the splice.

**Cross-language.** The headline is `kex@head / erlang` per benchmark (same
VM, so it isolates what the Kex compiler adds), next to `kex@head / X` for
every other language X. All are same-session ratios.

### Control

`control` is a fixed CPU-bound Erlang program. Its own round-to-round spread
measures how noisy the session was. A session whose control spread exceeds a
limit (initially a coefficient of variation of 3%) is published but marked
**unreliable**: its points are drawn hollow and it cannot raise a regression.
`kex@anchor` doubles as a second control, since its code never changes.

## What is measured

Each run of an implementation records three things:

1. **Process time**: wall time from spawn to exit, measured by the driver
   with a monotonic clock. Includes VM startup. This is what a user running
   a script feels.
2. **Kernel time**: the program times its own work, after its own warmup
   iterations, with its language's monotonic clock, and prints it as the
   last line of stdout: `bench kernel_ns=<integer>`. This excludes startup
   and JIT warmup, and is what the site's main charts use. BEAM startup
   (100–300 ms) against Node or Python (20–40 ms) would otherwise dominate
   short benchmarks and say nothing about the code.
3. **Peak RSS**: the process's maximum resident set size, from
   `/usr/bin/time -f %M` (GNU time) wrapped around the process. BEAM's
   baseline is large, and leaving memory out would flatter Kex.

Before a run counts, the driver checks the program's output checksum
against the benchmark's expected value. A wrong answer is a failed run, not
a fast one.

Separately, each session records **Kex compile time**: `kex` building every
benchmark program and slick, `R` times. It has no cross-language
counterpart, but users feel it, and it catches checker regressions.

### Counters

Timings are noisy; counters are not. The driver records counters for the
Kex-against-Kex implementations, so a regression can be explained and not
only detected. Which counters are trustworthy was measured on 2026-12-12
(see "Findings: counters" below). In short:

| Counter | Stable? | Tracks real cost? | Where available | Role |
|---|---|---|---|---|
| wall time (kernel, process) | no: ±10% on a VM | yes, by definition | everywhere | **the** metric, as same-session ratios |
| BEAM reductions | yes: ±0.03% | **no**: counts calls, not work in a body | everywhere, free | explanation only |
| BEAM GC words allocated | yes: identical across runs | partly: allocation only | everywhere, free | explanation only |
| hardware instructions (`instructions:u`) | yes | mostly; misses cache and memory effects | bare metal only | second regression signal where available |
| hardware cycles | no: follows clock speed and cache state | yes | bare metal only | not recorded |
| instructions under valgrind emulation | yes | as above | everywhere, but far too slow under the JIT | dropped: see Findings |

**Decision.** Wall time, compared within one session, stays the regression
metric. Counters never raise a regression on their own. They are shown next
to a flagged regression ("+12% reductions, +30% words allocated") to say
what changed, and charted on each benchmark's page.

BEAM's counters are read by the benchmark program itself, around the timed
region, in the process that does the work:
`process_info(self(), reductions)` and `erlang:statistics(garbage_collection)`.
They exist only for BEAM implementations (Kex, Erlang, Elixir, Gleam), so they never
appear on the cross-language page, where they could not be compared anyway.

### Findings: counters

Measured on 2026-12-12 on an Apple M-series Mac, in Docker Desktop's Linux
VM (aarch64, OTP 29, BeamAsm JIT).

**Hardware counters are not exposed inside the VM.** `perf stat -e
instructions:u,cycles:u` reports `<not supported>` in Docker Desktop's VM.
GitHub's hosted runners are cloud VMs and generally do not expose them
either. Instruction counts from hardware therefore need the phase 2 bare
metal server.

**BEAM counters are deterministic; wall time is not.** A binary-trees
program (depth 18, 20 iterations), five runs:

| | min | max | spread |
|---|---|---|---|
| wall time (ns) | 79 568 416 | 88 386 625 | 11% |
| reductions | 42 063 707 | 42 076 011 | 0.03% |
| GC words allocated | 19 924 018 | 19 924 018 | 0 |
| GC count | 58 | 58 | 0 |

**Reductions skew.** Two Erlang loops with the same calls per step, one
doing about ten times the floating-point work inside the function body
(3 000 000 steps, three runs each, medians):

| | lean | heavy | heavy ÷ lean |
|---|---|---|---|
| wall time (ms) | 30.9 | 226.7 | **7.3×** |
| reductions | 3 027 411 | 9 252 448 | **3.1×** |
| GC words allocated | 6 000 974 | 54 001 074 | 8.9× |

A reduction is charged per function call (and per BIF call, which is where
the heavy loop's 3.1× comes from: its `math:sqrt` calls), not per unit of
work. Work added inside a body, such as extra type tests or arithmetic that
the compiler emits, barely moves reductions. That is exactly the kind of
change Kex's code generation makes (for example #1087's `is_float` tests).
The words allocated tracked the heavy loop here only because its floats are
boxed; work that allocates nothing shows in neither counter.

**Instructions under emulation are not practical.** BEAM's JIT under
valgrind's cachegrind (`--trace-children=yes`, since `erl` is a script that
starts `beam.smp`) had not finished after 6 minutes on a program that takes
0.09 s natively, and was stopped. Emulated instruction counts are dropped
unless someone finds a JIT setting that makes them usable; the interpreter
flavour of the emulator would not measure the code users run.

## Fairness rules (cross-language)

### Benchmark specification

Every benchmark has a specification file, `benchmarks/<name>/spec.md`, that
fixes:

- the algorithm, precisely enough that two implementations cannot pick
  different complexity classes;
- the input (size, seed, or file), identical for every language;
- the expected output and its checksum;
- the kernel boundary: what is inside the timed region and what is setup;
- the warmup the program does before timing (a fixed number of kernel
  iterations, the same for every language).

### Entry rules

1. **One entry per language.** No "fast" and "idiomatic" variants side by
   side.
2. **Idiomatic.** Written the way a fluent user of the language writes
   production code: its usual data structures, its standard library, no
   unsafe or FFI escape hatches, no hand-written assembly-in-disguise.
3. **Standard library only.** No third-party packages, unless the
   specification names one for every language (for example, none of them
   get a JSON library beyond what ships with the runtime). Gleam ships only
   a compiler, and even its `gleam_stdlib` is a package, so its entries may
   use the Gleam team's own `gleam_stdlib`, `gleam_erlang`, `gleam_otp`,
   `gleam_json` and `gleam_regexp`, which wrap or stand in for what OTP
   ships. None of them has a monotonic
   clock, so each entry declares Erlang's as an external function.
   Rust ships no JSON, large integers, regular expressions or lightweight
   tasks, and C no fast regular expressions, so those entries use what their
   users do: the crates `serde_json`, `num-bigint`, `regex` and `tokio`, pinned
   in `tools/rust`, and PCRE2 with its JIT (POSIX's `regex.h` took five times as long).
4. **Reviewed.** Each entry should be reviewed by someone who uses that
   language. The site links every entry's source and invites pull requests.
5. **Same algorithm.** Enforced by the specification and by review.
6. **Kex gets no special treatment.** A Kex entry may not use anything an
   ordinary user would not write, and Kex compiler changes made to win one
   benchmark must make sense for ordinary programs.

### Runtime configuration

**Decision.** Each runtime runs in the configuration its production users
run, pinned to an exact version recorded in every result file. The current
choice, to be confirmed when the suite is written:

| Runtime | Configuration |
|---|---|
| Kex | Release build; programs compiled ahead to `.beam`; started with the same `erl` flags as Erlang |
| Erlang | `erlc`-compiled modules, BeamAsm JIT (OTP default), started with `erl -noshell` |
| Elixir | compiled ahead with `elixirc` (not `elixir script.exs`, which compiles at startup) |
| Gleam | compiled ahead with `gleam export erlang-shipment`, its production build; started with the same `erl` flags as Erlang |

**Decision.** The process that runs a BEAM entry's `main` (Kex, Erlang,
Elixir and Gleam; not the control) starts with a minimum heap of 1M words
(`MAIN_HEAP_WORDS` in `tools/suite.kex`), set by the runner, not the entry.
Without it a kernel's time depends on how far `main` grew the heap before the
clock started: an unrelated allocation moved pipeline's Erlang kernel from 32
to 21 ms, and the Kex and Erlang kernels, identical in BEAM assembly, timed
38 and 32 ms (kexhq/kex#1279). It is a setting users tune in their own systems,
not part of a language. Only that process gets it, so a benchmark spawning many
processes is not multiplied by it. It raises BEAM entries' peak memory to at
least 8 MB.

From 2026-12-20 to the change to 1M it was 16M words, enough to hold
pipeline's 5M-element list. On the runners that made kernels which allocate as
they compute much slower: the same Kex build took 2.3x as long on nbody and
1.6x on pidigits, Erlang 1.7x on nbody and binary-trees, while json-roundtrip,
string-build and pipeline gained 25 to 57%; over every benchmark, Kex's time
did not change (geometric mean 1.015). In a Linux container 1M was fastest in
the most benchmarks for both Kex and Erlang.
| Ruby | CRuby with YJIT enabled (`--yjit`), as Rails enables by default |
| Python | CPython default build (its experimental JIT and free-threading off, since they are off by default) |
| Node | default flags |
| Bun | default flags |
| C | GCC, `-O2 -ffp-contract=off` (every spec fixes float expressions as written; a fused multiply-add changes them). The compiler is `$CC` |
| Rust | `rustc -C opt-level=3`, edition 2021, standard library only, except the crates in `tools/rust`, built by Cargo's release profile |
| Haskell | GHC `-O2`, only the libraries GHC ships with (`base`, `containers`, `text`) |

**Kex's other backends.** `kex-js` and `kex-native` are the same source files
as `kex@head`'s, compiled with `-P browser` (run with Node's default flags) and
`-P native` (`kex` calls clang with `-O2`; the clang is `$KEX_CLANG`). Both
backends are experimental. An entry the compiler refuses with `KEXEB-0041`, as
using something the backend lacks, is left out and is not a failure; it joins
by itself once the backend supports it. An entry that fails any other way is
recorded as one failure and not run again in that session. In the daily session
that includes a kex-native entry that uses more than 10 GB of memory, which a
control group stops in the warmup round; the measured rounds run without one.
Otherwise a single entry can use up the runner's 16 GB and end the session
without a result, as on 2027-01-02. The result file
lists refusals under `unsupported`, and a benchmark's section says which backend
the latest session is missing, and why. They have a
second chart per benchmark, with kex-beam and the native languages, and have no `kex@prev` counterpart, and their compile
time is not measured. Beside them the site calls `kex@head` **kex-beam**; the
result files keep `kex@head` and `kex@prev`, which name the build.

**Native references.** Rust has an entry for every benchmark. C and
Haskell have them for the benchmarks kex-native can run: nbody, spectral-norm,
interpreter, map-heavy, string-build and startup in both, regex-redux in C and
pidigits in Haskell. C ships no map, so its entries carry the small one a C
program would. A benchmark
without an entry is not run for that language, and is not a failure. They appear
in each benchmark's table and on its second chart, beside Kex's backends:
twelve series are more than one chart can tell apart. Haskell is the closest of the three to Kex, being
functional and immutable, and its entries are written that way, with
records and lists.

Versions are pinned in `.github/workflows/bench.yml` and recorded in every
result file by the driver. A runtime upgrade is a deliberate pull request
that changes the pinned version. The site draws it as a vertical marker on every chart, so a
competitor getting faster is never mistaken for Kex getting slower.

### Suite commitment

**Decision.** Benchmarks are added before their results are known, and
never removed because Kex loses them. A benchmark is removed only if its
specification turns out to be unfair, with the reason recorded in its
`spec.md`. Benchmarks Kex loses are what make the others believable.

## Starting suite

Chosen to cover different kinds of work, not to flatter Kex:

| Benchmark | Stresses | Notes |
|---|---|---|
| `nbody` | float arithmetic | |
| `spectral-norm` | float arithmetic, loops | |
| `fannkuch-redux` | integer arrays, permutations | lists vs arrays matters; spec fixes the algorithm |
| `binary-trees` | allocation, GC | |
| `json-roundtrip` | parse and serialise a fixed 5 MB JSON document | each runtime's built-in JSON |
| `string-build` | concatenation, splitting, search | |
| `map-heavy` | insert, lookup, update on a large map | |
| `bigint-pidigits` | arbitrary-precision integers | |
| `regex-redux` | regular expressions | each runtime's built-in engine |
| `process-ring` | message passing between many lightweight workers | Node/Bun/Python/Ruby use their idiomatic concurrency (workers, threads, fibers); labelled clearly, since BEAM is built for this |
| `startup` | `hello world`, process time only | VM startup, reported on its own |
| `server-calls` | requests and replies between many clients and one stateful server | added later: each language's usual server; labelled clearly, as `process-ring` is |
| `parallel-map` | CPU-bound work split over the cores | added later: the ratios depend on the machine's core count |
| `interpreter` | variants, pattern matching, small maps | added later: a tree-walking interpreter |
| `binary-parse` | reading packed binary data byte by byte | added later: bit patterns, where a language has them |
| `pipeline` | filter → map → filter → map → sum over a list | added later: the shape most collection code has; each language writes the chain as its guides teach |

Kex-only tier (regression tracking, no cross-language chart):

- `slick`: the real application benchmark (see the `../slick` repository),
  run through `TEY_KEX`;
- compile time of the suite (built) and of slick (later).

### Compile time

After the runtime rounds, the driver compiles every Kex entry again for each
kex build, in `BENCH_COMPILE_ROUNDS` (5) shuffled rounds, each compile into an
empty directory with `KEX_CACHE=off`, so each one does all its work. kex@head
and kex@prev alternate within a round. The report sums each round into the
time to compile the whole suite, and pairs kex@head with kex@prev round by
round, exactly as run times are paired; a compile slowdown beyond the
threshold appears in the regression list like a runtime one.

### One line with -e

Then every implementation whose language runs a line from its command line
(`kex -e`, `erl -eval`, `elixir -e`, `ruby -e`, `python3 -c`, `node -e`,
`bun -e`, `ghc -e`; `Suite.evalCommand`) runs one, printing `round + 2`, in
an untimed round 0 and `BENCH_COMPILE_ROUNDS` shuffled rounds. The time is
the whole process, from start to exit: what a quick check from the shell
costs, start-up and compiling the line included, which compiling the suite
hides. Each round's line is new, so no cache answers it, and a wrong answer
is a failure. Each runtime uses its run configuration (YJIT for Ruby), but
the BEAM gets no main-process heap, as the line allocates nothing. kex@head
is paired with kex@prev round by round, and a slowdown beyond the threshold
appears in the regression list. Gleam, C and Rust have no such mode.

## Hardware

**Decision.** The design does not depend on which machine runs the
benchmarks: a machine only has to be stable for the length of one session.
A better machine narrows the confidence intervals, so smaller regressions
become visible.

- **Phase 1: GitHub-hosted runners.** Free. Expect wide intervals; only
  regressions of several percent will be flagged. Enough to build and prove
  the driver, the data format and the site.
- **Phase 2: a dedicated server** (bare metal, not a shared cloud VM),
  registered as a self-hosted runner with the label `bench`. Turbo and
  frequency scaling off, the benchmark pinned to isolated cores, nothing
  else running. Exposes hardware counters, which VMs do not (see
  "Findings: counters").

Every result records a **machine ID** (hostname, CPU model, core count,
memory, kernel). A machine change is a marked break on every chart; because
all charts plot same-session ratios, the series stays comparable across it.

**Self-hosted runner security.** The `bench` runner only runs the dispatched
workflows of the bench repository, never workflows triggered by pull
requests, because a self-hosted runner executes whatever code a job gives it.

## Repository layout

A separate repository, `kexhq/bench`:

```
benchmarks/
  nbody/
    spec.md             # the algorithm every entry must follow
    expected.txt        # the output every entry must print
    kex/nbody.kex
    erlang/nbody.erl
    elixir/nbody.ex
    gleam/nbody.gleam
    ruby/nbody.rb
    python/nbody.py
    node/nbody.mjs
    bun/nbody.ts
  ...
control/erlang/control.erl
control/expected.txt
tools/
  suite.kex             # the benchmarks, their arguments, how to build and run each language
  driver.kex            # builds, runs, checks and records a session
  stats.kex             # medians and their intervals
  report.kex            # reads results/, writes the site
  chart.kex             # SVG line charts
  build-kex.sh          # builds one kex commit for the workflow's cache
  build-gleam.sh        # builds one Gleam entry, inside a project made for it
  gleam/                # the packages the Gleam entries use, pinned
results/
  2026-12-12-<machine>.json
site/                   # the stylesheet and icon the generator copies
```

**Decision.** The "no Python, JavaScript or TypeScript" rule is
`kexhq/kex`'s. `kexhq/bench` is a different repository, and its Python,
JavaScript and TypeScript benchmark entries are the things being measured.
The driver, the report program and the site generator are still Kex.

`results/` is append-only and is the only history: no database. The site
can be regenerated from it at any time, which also lets the statistics
change later and be reapplied to all of history.

## Result file

One JSON file per session. Raw samples are kept, not just medians, so
anything can be recomputed:

```json
{
  "schema": 1,
  "session": {
    "date": "2026-12-12",
    "started": "2026-12-12T03:00:04Z",
    "seed": 912374,
    "rounds": 15,
    "reliable": true
  },
  "machine": {
    "id": "gh-ubuntu-24.04-x64",
    "cpu": "AMD EPYC 7763",
    "cores": 4,
    "memory_mb": 16384,
    "kernel": "6.8.0-1017-azure",
    "counters": false
  },
  "implementations": {
    "kex@head":   { "version": "0.9.0-dev", "sha": "2e4f6222", "otp": "28.1" },
    "kex@prev":   { "version": "0.9.0-dev", "sha": "5d83d3ff", "otp": "28.1" },
    "kex@anchor": { "version": "0.5.0",     "sha": "a1b2c3d4", "otp": "28.1" },
    "erlang":     { "version": "OTP 28.1" },
    "elixir":     { "version": "1.19.2", "otp": "28.1" },
    "ruby":       { "version": "3.4.7", "flags": ["--yjit"] },
    "python":     { "version": "3.14.1" },
    "node":       { "version": "24.11.0" },
    "bun":        { "version": "1.3.2" },
    "control":    { "version": "1" }
  },
  "results": [
    {
      "benchmark": "nbody",
      "implementation": "kex@head",
      "samples": [
        { "round": 1, "order": 4, "kernelNs": 812345678, "processNs": 1012345678,
          "rssKb": 61234, "instructions": null,
          "reductions": 42070579, "gc_words": 19924018, "gc_count": 58, "ok": true }
      ]
    }
  ],
  "compile": [
    { "target": "slick", "implementation": "kex@head", "samples_ns": [4123456789] }
  ],
  "failures": [
    { "benchmark": "regex-redux", "implementation": "bun", "round": 3,
      "reason": "checksum mismatch" }
  ],
  "unsupported": [
    { "benchmark": "fannkuch-redux", "implementation": "kex-js",
      "reason": "... [KEXEB-0041]: Error, the JavaScript backend does not support `lists.reverse/2` yet" }
  ]
}
```

The driver writes it; the report program reads it with Kex's `JSON`. The
`schema` number changes whenever the format does, and the report program
reads every schema version it has ever produced.

## Workflow

`.github/workflows/bench.yml` in `kexhq/bench`:

```
on:
  workflow_dispatch: daily at 03:37 UTC by an external cron job, or by hand
                     (optional inputs: kex SHA, benchmarks to run)

jobs:
  session:           runs-on: ubuntu-latest   (phase 2: [self-hosted, bench])
    1. install the runtimes pinned in the workflow
    2. build kex@head, kex@prev, kex@anchor (Release); cache anchor and prev
    3. compile every entry; time Kex compiles
    4. driver: warmup round + R shuffled rounds, check outputs
    5. commit results/<date>-<machine>.json to main

  bisect:            needs: session; only when a regression is suspected
    for each commit between kex@prev and kex@head:
      build it, run only the flagged benchmark against kex@prev
    record the first commit whose ratio crosses the threshold
    -> results/<date>-<machine>.bisect.json; the flag becomes "confirmed"
       and names the commit and its pull request

  site:              needs: [session, bisect]; runs-on: ubuntu-latest
    1. report program reads results/*.json, computes ratios and intervals
    2. renders HTML and SVG
    3. deploys to GitHub Pages (custom domain bench.kex.run via CNAME)
```

A day with several merges is why bisect exists: the daily session can only
say "something between yesterday and today"; bisect names the commit.

## Site

Static HTML and SVG, generated by the report program, in the look of
kex.run and docs.kex.run. No client-side scripts: hovering or focusing a
session on a chart draws a crosshair and a card with every implementation's
value there, in CSS alone. Values that are good news for Kex are green and
bad news red, and the text always says which ("▲ kex 4.6% faster"), only
when the 95% interval of the paired ratio excludes 1.

The first version is a single page (every benchmark's chart and latest
table, and the regression list); the pages below are where it goes.

Pages:

- **Overview.** `kex@head / erlang` and `kex@head / kex@anchor` over time,
  as small multiples (one small chart per benchmark), plus the latest
  regressions.
- **Benchmark.** Every implementation's same-session ratio to Erlang over
  time; kernel time, process time and memory charts; the specification;
  the source of every entry.
- **Regressions.** Suspected and confirmed flags, each with its interval,
  its bisect result, and links to the commit and pull request.
- **Session.** One day: machine, versions, control spread, every raw sample,
  failures, and a link to the result file.
- **Methodology.** This document's rules, in user-facing words: why ratios,
  why kernel time, the entry rules, how to contribute.

Annotations drawn on every time-series chart:

- runtime version changes (any implementation);
- machine changes;
- anchor splices;
- Kex releases;
- unreliable sessions (hollow points).

## Prerequisites in Kex

The driver and the Kex entries need two things:

1. **A monotonic clock** (#1092). `DateTime.epochNanos()` is wall-clock
   time and can jump. Added as `Time.monotonicNanos() -> Integer`, backed
   by `erlang:monotonic_time(nanosecond)` and `std::chrono::steady_clock`.
   It is not part of the `Time.Clock` capability: every member of a
   capability is required, so adding one would break every clock
   replacement, `Mock.Clock` included.
2. **Running a subprocess.** Already in the stdlib:
   `Process.run(command, args, timeout)` returns the exit code, stdout and
   stderr, and kills the child's process group if it overruns, which the
   driver wants anyway for a hung entry.

## Order of work

**Decision.** Build the smallest complete version first, with every
language from the start, and let its data settle what is still open
(hardware, rounds, thresholds).

1. **Prerequisite in `kexhq/kex`**: the monotonic clock, #1092 (see
   "Prerequisites in Kex").
2. **First version of `kexhq/bench`**:
   - three benchmarks: `binary-trees`, `nbody`, `json-roundtrip`;
   - every implementation: `kex@head`, `kex@prev`, `kex@anchor`, `erlang`,
     `elixir`, `gleam`, `ruby`, `python`, `node`, `bun`, and `control`;
   - runtimes installed by their official setup actions
     (`erlef/setup-beam` for Erlang, Elixir and Gleam, `ruby/setup-ruby`,
     `actions/setup-python`, `actions/setup-node`, `oven-sh/setup-bun`),
     pinned in the workflow;
   - the daily workflow on GitHub-hosted runners, one result file per day;
   - the site with the overview, benchmark and session pages.

   Estimated session length: 10 implementations × 16 rounds × 3 benchmarks
   at 1–2 s a run, about 10–15 minutes.
3. **After two weeks of data**: read the interval widths and the control's
   spread. Set `R` and the per-benchmark thresholds from them, and decide
   whether a dedicated server is worth paying for.
4. **Then grow the suite** to the rest of "Starting suite", and add the
   bisect job and the regressions page.

## Rejected alternatives

- **Comparing today's absolute times with stored history.** Breaks with
  every machine change and drifts with machine state. Replaced by
  same-session comparison.
- **hyperfine as the driver.** Trusted and convenient, but it runs all
  samples of one command before the next, which is exactly the ordering
  bias interleaving removes. Calling it once per sample would leave it
  little to do beyond what the driver does anyway.
- **A combined score across benchmarks.** Hides what matters, and invites
  arguing about the weights.
- **Chaining day-to-day ratios into the trend.** Errors accumulate; the
  fixed anchor does not have that problem.
- **A client-side charting library.** Adds JavaScript for what build-time
  SVG already does.
- **Cycle counts.** They follow clock speed and cache state, so they are
  nearly as noisy as time and add nothing to it.
- **Reductions as the regression metric.** Deterministic and free, but they
  count calls, not work: a loop doing 7.3× the work showed 3.1× the
  reductions. Kept as an explanation next to the timings.
- **A virtual machine (QEMU with KVM, Docker) for stable timings.** The
  guest runs on the host's real CPU, sharing its caches, clock and
  interruptions, so it is no steadier than the host, and it hides the
  hardware counters. Only full emulation is deterministic, and that
  measures instructions, not time (see "Findings: counters").

## Open questions

1. Which release is the first anchor? It must build on the pinned OTP.
2. `R` = 15 rounds: enough on GitHub runners? To be set from the first
   week's interval widths.
3. Should `process-ring` be on the cross-language page at all, given how
   differently the runtimes do concurrency, or only on the Kex-vs-Erlang
   and Kex-vs-Elixir pages?
4. Who reviews each language's entries before launch?
