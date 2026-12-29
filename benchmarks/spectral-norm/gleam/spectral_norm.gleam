import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/result

/// The spectral norm of the infinite matrix A, truncated to n×n, by the power
/// method: ten rounds of multiplying by AᵀA.
fn entry(i: Int, j: Int) -> Float {
  1.0 /. int.to_float({ i + j } * { i + j + 1 } / 2 + i + 1)
}

/// The product with a matrix given by its entries; each row's sum runs over j
/// in order, as the spec fixes.
fn multiply(u: List(Float), matrix: fn(Int, Int) -> Float) -> List(Float) {
  list.index_map(u, fn(_, i) {
    list.index_fold(u, 0.0, fn(sum, x, j) { sum +. matrix(i, j) *. x })
  })
}

fn times_ata(u: List(Float)) -> List(Float) {
  u
  |> multiply(entry)
  |> multiply(fn(i, j) { entry(j, i) })
}

fn dot(a: List(Float), b: List(Float)) -> Float {
  list.zip(a, b)
  |> list.fold(0.0, fn(sum, pair) { sum +. pair.0 *. pair.1 })
}

fn kernel(n: Int) -> Float {
  let ones = list.repeat(1.0, n)
  let #(u, v) =
    int.range(from: 0, to: 10, with: #(ones, ones), run: fn(state, _) {
      let half = times_ata(state.0)
      #(times_ata(half), half)
    })
  let assert Ok(norm) = float.square_root(dot(u, v) /. dot(v, v))
  norm
}

pub fn main(args: List(String)) -> Nil {
  let n = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(1000)
    [] -> 1000
  }
  let _warmup = kernel(n)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(n)
  let elapsed = monotonic_time(1_000_000_000) - started
  io.println(float.to_string(float.to_precision(results, 9)))
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
