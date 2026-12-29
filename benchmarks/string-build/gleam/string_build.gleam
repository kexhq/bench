import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string

/// Builds a text line by line, then takes it apart again.
fn kernel(count: Int) -> List(Int) {
  let text =
    int.range(from: count - 1, to: -1, with: [], run: fn(lines, i) {
      let line =
        "item-" <> int.to_string(i) <> ":" <> int.to_string(i * i % 1000)
      [line, ..lines]
    })
    |> string.join("\n")
  let fields =
    text |> string.split("\n") |> list.filter_map(string.split_once(_, ":"))
  let total =
    list.fold(fields, 0, fn(sum, field) {
      sum + result.unwrap(int.parse(field.1), 0)
    })
  let named = list.count(fields, fn(field) { string.contains(field.0, "99") })
  [string.length(text), total, named]
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(300_000)
    [] -> 300_000
  }
  let _warmup = kernel(count)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(count)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
