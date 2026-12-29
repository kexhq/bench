import gleam/erlang/process
import gleam/int
import gleam/io
import gleam/list
import gleam/result

const parts = 64

fn is_indivisible(n: Int, divisor: Int) -> Bool {
  case divisor * divisor > n {
    True -> True
    False ->
      case n % divisor {
        0 -> False
        _ -> is_indivisible(n, divisor + 2)
      }
  }
}

fn is_prime(n: Int) -> Bool {
  case n < 3 {
    True -> n == 2
    False -> n % 2 != 0 && is_indivisible(n, 3)
  }
}

/// How many primes there are from `from` up to `to`, and their sum.
fn primes(from: Int, to: Int) -> #(Int, Int) {
  int.range(from:, to:, with: #(0, 0), run: fn(found, n) {
    case is_prime(n) {
      True -> #(found.0 + 1, found.1 + n)
      False -> found
    }
  })
}

fn kernel(limit: Int) -> List(Int) {
  let width = limit / parts
  let results = process.new_subject()
  int.range(from: 0, to: parts, with: Nil, run: fn(_, p) {
    process.spawn(fn() {
      process.send(results, primes(p * width, { p + 1 } * width))
    })
    Nil
  })
  let #(count, sum) =
    int.range(from: 0, to: parts, with: #(0, 0), run: fn(total, _) {
      let found = process.receive_forever(results)
      #(total.0 + found.0, total.1 + found.1)
    })
  [count, sum]
}

pub fn main(args: List(String)) -> Nil {
  let limit = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(2_000_000)
    [] -> 2_000_000
  }
  let _warmup = kernel(limit)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(limit)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
