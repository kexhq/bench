import gleam/int
import gleam/io
import gleam/list
import gleam/result

/// Flips the front of every permutation of 0..n-1 until 0 leads, counting
/// flips. Permutations come in the Benchmarks Game's order, so the checksum
/// (flips added for even-numbered permutations, subtracted for odd) matches.
fn flips(perm: List(Int), done: Int) -> Int {
  case perm {
    [] | [0, ..] -> done
    [k, ..] -> {
      let #(front, back) = list.split(perm, k + 1)
      flips(list.fold(front, back, list.prepend), done + 1)
    }
  }
}

/// Moves the first element to position r, shifting the ones before it left.
fn rotate(perm: List(Int), r: Int) -> List(Int) {
  case perm {
    [] -> []
    [first, ..rest] -> {
      let #(front, back) = list.split(rest, r)
      list.append(front, [first, ..back])
    }
  }
}

/// Resets the counters below r: count[r - 1] = r, down to r = 1.
fn refill(count: List(Int), r: Int) -> List(Int) {
  case r {
    1 -> count
    _ -> {
      let #(front, back) = list.split(count, r - 1)
      refill(list.append(front, [r, ..list.drop(back, 1)]), r - 1)
    }
  }
}

/// The next permutation, its counters and where they changed, or an error
/// after the last.
fn advance(
  perm: List(Int),
  count: List(Int),
  r: Int,
  n: Int,
) -> Result(#(List(Int), List(Int), Int), Nil) {
  case list.split(count, r) {
    #(front, [current, ..back]) if r < n -> {
      let rotated = rotate(perm, r)
      let left = current - 1
      let counted = list.append(front, [left, ..back])
      case left > 0 {
        True -> Ok(#(rotated, counted, r))
        False -> advance(rotated, counted, r + 1, n)
      }
    }
    _ -> Error(Nil)
  }
}

fn search(
  perm: List(Int),
  count: List(Int),
  r: Int,
  n: Int,
  index: Int,
  checksum: Int,
  most: Int,
) -> #(Int, Int) {
  let filled = refill(count, r)
  let flipped = flips(perm, 0)
  let sum = case index % 2 {
    0 -> checksum + flipped
    _ -> checksum - flipped
  }
  let most = int.max(most, flipped)
  case advance(perm, filled, 1, n) {
    Ok(#(next, counted, from)) ->
      search(next, counted, from, n, index + 1, sum, most)
    Error(Nil) -> #(sum, most)
  }
}

fn kernel(n: Int) -> #(Int, Int) {
  let perm = int.range(from: n - 1, to: -1, with: [], run: list.prepend)
  search(perm, list.repeat(0, n), n, n, 0, 0, 0)
}

pub fn main(args: List(String)) -> Nil {
  let n = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(10)
    [] -> 10
  }
  let _warmup = kernel(n)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(n)
  let elapsed = monotonic_time(1_000_000_000) - started
  let #(checksum, most) = results
  io.println(int.to_string(checksum))
  io.println(
    "Pfannkuchen(" <> int.to_string(n) <> ") = " <> int.to_string(most),
  )
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
