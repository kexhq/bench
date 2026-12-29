import gleam/erlang/process.{type Subject}
import gleam/int
import gleam/io
import gleam/list
import gleam/otp/actor
import gleam/result

const clients = 50

type Tally {
  Tally(count: Int, total: Int)
}

type Message {
  Add(amount: Int, reply_to: Subject(Int))
  Total(reply_to: Subject(Int))
  Shutdown
}

fn handle_message(tally: Tally, message: Message) {
  case message {
    Add(amount, reply_to) -> {
      let count = tally.count + 1
      process.send(reply_to, count)
      actor.continue(Tally(count:, total: tally.total + amount))
    }
    Total(reply_to) -> {
      process.send(reply_to, tally.total)
      actor.continue(tally)
    }
    Shutdown -> actor.stop()
  }
}

/// One client: every call waits for its answer before the next is made.
fn client(tally: Subject(Message), amount: Int, calls: Int) -> Int {
  int.range(from: 0, to: calls, with: 0, run: fn(sum, _) {
    sum + process.call(tally, 5000, Add(amount, _))
  })
}

fn kernel(calls: Int) -> List(Int) {
  let assert Ok(started) =
    actor.new(Tally(count: 0, total: 0))
    |> actor.on_message(handle_message)
    |> actor.start
  let tally = started.data
  let sums = process.new_subject()
  int.range(from: 1, to: clients + 1, with: Nil, run: fn(_, id) {
    process.spawn(fn() { process.send(sums, client(tally, id, calls)) })
    Nil
  })
  let answered =
    int.range(from: 0, to: clients, with: 0, run: fn(sum, _) {
      sum + process.receive_forever(sums)
    })
  let total = process.call(tally, 5000, Total)
  process.send(tally, Shutdown)
  [answered, total]
}

pub fn main(args: List(String)) -> Nil {
  let calls = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(4000)
    [] -> 4000
  }
  let _warmup = kernel(calls)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(calls)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
