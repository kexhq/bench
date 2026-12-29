import gleam/int
import gleam/io
import gleam/list
import gleam/result

type Tree {
  Leaf
  Node(left: Tree, right: Tree)
}

fn build(depth: Int) -> Tree {
  case depth {
    0 -> Leaf
    _ -> Node(build(depth - 1), build(depth - 1))
  }
}

fn check(tree: Tree) -> Int {
  case tree {
    Leaf -> 1
    Node(left, right) -> 1 + check(left) + check(right)
  }
}

fn sum_of_checks(depth: Int, iterations: Int, sum: Int) -> Int {
  case iterations {
    0 -> sum
    _ -> sum_of_checks(depth, iterations - 1, sum + check(build(depth)))
  }
}

fn rows(depth: Int, max_depth: Int) -> List(String) {
  case depth > max_depth {
    True -> []
    False -> {
      let iterations = int.bitwise_shift_left(1, max_depth - depth + 4)
      let row =
        int.to_string(iterations)
        <> "\t trees of depth "
        <> int.to_string(depth)
        <> "\t check: "
        <> int.to_string(sum_of_checks(depth, iterations, 0))
      [row, ..rows(depth + 2, max_depth)]
    }
  }
}

fn kernel(n: Int) -> List(String) {
  let max_depth = int.max(6, n)
  let stretch = max_depth + 1
  let stretch_line =
    "stretch tree of depth "
    <> int.to_string(stretch)
    <> "\t check: "
    <> int.to_string(check(build(stretch)))
  let long_lived = build(max_depth)
  let middle = rows(4, max_depth)
  let long_line =
    "long lived tree of depth "
    <> int.to_string(max_depth)
    <> "\t check: "
    <> int.to_string(check(long_lived))
  [stretch_line, ..list.append(middle, [long_line])]
}

pub fn main(args: List(String)) -> Nil {
  let n = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(16)
    [] -> 16
  }
  let _warmup = kernel(n)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(n)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, io.println)
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
