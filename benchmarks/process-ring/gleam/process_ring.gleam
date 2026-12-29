import gleam/erlang/process.{type Pid, type Subject}
import gleam/int
import gleam/io
import gleam/list
import gleam/result

const ring = 503

/// The token passes from worker to worker; each worker knows only the next.
type Message {
  Wire(next: Subject(Message))
  Token(Int)
}

fn pass(
  id: Int,
  inbox: Subject(Message),
  next: Subject(Message),
  done: Subject(Int),
) -> Nil {
  case process.receive_forever(inbox) {
    Token(0) -> process.send(done, id)
    Token(n) -> {
      process.send(next, Token(n - 1))
      pass(id, inbox, next, done)
    }
    Wire(next) -> pass(id, inbox, next, done)
  }
}

/// A worker sends back its inbox, waits to be told its neighbour, then passes
/// tokens on.
fn worker(id: Int, done: Subject(Int)) -> #(Pid, Subject(Message)) {
  let ready = process.new_subject()
  let pid =
    process.spawn_unlinked(fn() {
      let inbox = process.new_subject()
      process.send(ready, inbox)
      case process.receive_forever(inbox) {
        Wire(next) -> pass(id, inbox, next, done)
        Token(_) -> Nil
      }
    })
  #(pid, process.receive_forever(ready))
}

fn kernel(hops: Int) -> Int {
  let done = process.new_subject()
  let workers =
    int.range(from: ring, to: 0, with: [], run: list.prepend)
    |> list.map(worker(_, done))
  let assert [#(_, first), ..rest] = workers
  let neighbours = list.append(list.map(rest, fn(w) { w.1 }), [first])
  list.zip(workers, neighbours)
  |> list.each(fn(pair) { process.send(pair.0.1, Wire(pair.1)) })
  process.send(first, Token(hops))
  let finisher = process.receive_forever(done)
  list.each(workers, fn(w) { process.kill(w.0) })
  finisher
}

pub fn main(args: List(String)) -> Nil {
  let hops = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(500_000)
    [] -> 500_000
  }
  let _warmup = kernel(hops)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(hops)
  let elapsed = monotonic_time(1_000_000_000) - started
  io.println(int.to_string(results))
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
