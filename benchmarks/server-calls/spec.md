# server-calls

Many clients calling one server that keeps state, each waiting for its
answer before calling again: the cost of a request and its reply, and of a
server many processes share. Where `process-ring` sends bare messages, this
uses what each language gives people to write a server with.

The BEAM is built for this, so the comparison is labelled, not hidden. Every
language uses the concurrency it ships with, as in `process-ring`:

| Language | Server | A call |
|---|---|---|
| Kex | a `serving` block | a `slot`, whose `Result` the client handles |
| Erlang | a `gen_server` | `gen_server:call` |
| Elixir | a `GenServer` | `GenServer.call` |
| Gleam | a `gleam_otp` actor | `process.call` |
| Ruby | a `Thread` reading a `Thread::Queue` | a request carrying the client's own queue |
| Python | an `asyncio` task reading an `asyncio.Queue` | a request carrying a future |
| Node, Bun | an `async` function reading a promise-based inbox written in the entry | a request carrying a promise's `resolve` |
| Rust | a `thread` reading an `mpsc` channel | a request carrying the client's own channel |

BEAM clients run in parallel and the server is preempted fairly; Python's
and JavaScript's all run on one thread. That difference is part of what the
numbers show.

## Input

One argument, `calls`, how many calls each client makes. The suite's value
is in `tools/suite.kex`.

## Kernel

1. Start a server whose state is two integers, `count` and `total`, both 0.
   It answers two requests: `add(amount)` adds 1 to `count` and `amount` to
   `total`, and answers the new `count`; `total` answers `total`.
2. Start 50 clients, numbered 1 to 50. Client `i` calls `add(i)` `calls`
   times, one after another, and sums the counts it is answered.
3. Wait for every client and sum their sums. Every count from 1 to
   `50 · calls` is answered once, so this does not depend on the order.
4. Ask the server for `total`, then stop it.

Print the sum of the answers, then `total`.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
