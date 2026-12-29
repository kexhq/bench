import gleam/int
import gleam/io
import gleam/list
import gleam/result

fn kernel(numbers: List(Int)) -> Int {
  numbers
  |> list.filter(fn(i) { i % 3 != 0 })
  |> list.map(fn(i) { i * i % 1_000_003 })
  |> list.filter(int.is_even)
  |> list.map(fn(x) { x / 2 })
  |> int.sum
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(5_000_000)
    [] -> 5_000_000
  }
  let numbers = int.range(from: count, to: 0, with: [], run: list.prepend)
  let _warmup = kernel(numbers)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(numbers)
  let elapsed = monotonic_time(1_000_000_000) - started
  io.println(int.to_string(results))
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
