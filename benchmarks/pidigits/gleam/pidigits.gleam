import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string

/// The digits of pi from the unbounded spigot (Gibbons). Found digits are
/// collected newest first.
fn spigot(
  left: Int,
  k: Int,
  acc: Int,
  den: Int,
  num: Int,
  found: List(Int),
) -> List(Int) {
  case left {
    0 -> list.reverse(found)
    _ -> {
      let k = k + 1
      let odd = k * 2 + 1
      let acc = { acc + num * 2 } * odd
      let den = den * odd
      let num = num * k
      case num > acc {
        True -> spigot(left, k, acc, den, num, found)
        False -> {
          let digit = { num * 3 + acc } / den
          case { num * 4 + acc } / den == digit {
            True ->
              spigot(left - 1, k, { acc - den * digit } * 10, den, num * 10, [
                digit,
                ..found
              ])
            False -> spigot(left, k, acc, den, num, found)
          }
        }
      }
    }
  }
}

fn kernel(count: Int) -> List(Int) {
  spigot(count, 0, 0, 1, 1, [])
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(5000)
    [] -> 5000
  }
  let _warmup = kernel(count)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(count)
  let elapsed = monotonic_time(1_000_000_000) - started
  let last = list.drop(results, list.length(results) - 10)
  io.println(string.concat(list.map(last, int.to_string)))
  io.println(int.to_string(int.sum(results)))
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
