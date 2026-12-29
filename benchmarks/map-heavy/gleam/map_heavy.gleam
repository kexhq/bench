import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/result

/// Insert, update, delete and look up on one large dict, each step a new dict.
fn kernel(count: Int) -> List(Int) {
  let inserted =
    int.range(from: 0, to: count, with: dict.new(), run: fn(d, i) {
      dict.insert(d, i * 7919 % count, i)
    })
  let updated =
    int.range(from: 0, to: 2 * count, with: inserted, run: fn(d, i) {
      dict.upsert(d, i * 31 % count, fn(value) {
        option.unwrap(value, 0) + i % 7
      })
    })
  let pruned =
    int.range(from: 0, to: { count - 1 } / 3 + 1, with: updated, run: fn(d, i) {
      dict.delete(d, i * 3)
    })
  let total =
    int.range(from: 0, to: count, with: 0, run: fn(sum, i) {
      sum + result.unwrap(dict.get(pruned, i * 13 % count), 0)
    })
  [dict.size(pruned), total]
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(200_000)
    [] -> 200_000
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
