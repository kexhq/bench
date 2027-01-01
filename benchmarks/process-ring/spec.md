# process-ring

A token passed around a ring of 503 concurrent workers, each of which knows
only the next: the cost of handing a message from one lightweight worker to
another. The Benchmarks Game's former thread-ring.

The BEAM is built for this, so the comparison is labelled, not hidden. Every
language uses the lightweight concurrency it ships with, except Rust, which
ships none and uses Tokio:

| Language | Worker | Inbox |
|---|---|---|
| Kex, Erlang, Elixir, Gleam | a BEAM process | its mailbox (in Gleam, through a typed `Subject`) |
| Ruby | a `Thread` | a `Thread::Queue` |
| Python | an `asyncio` task | an `asyncio.Queue` |
| Node, Bun | an `async` function | a promise-based inbox written in the entry (the language has none) |
| Rust | a Tokio task, on its multi-threaded runtime | a Tokio `mpsc` channel |

BEAM processes are preemptively scheduled across cores and copy each
message; JavaScript's async functions all run on one thread and hand over
a reference. That difference is part of what the numbers show.

## Input

One argument, `hops`. The suite's value is in `tools/suite.kex`.

## Kernel

1. Start 503 workers, numbered 1 to 503, and tell each the next one
   (worker 503's next is worker 1).
2. Send the token `hops` to worker 1.
3. A worker that receives a token `n` greater than 0 sends `n - 1` to the
   next worker. The worker that receives 0 reports its number.
4. Stop every worker.

Print the reporting worker's number: `hops mod 503 + 1`.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
