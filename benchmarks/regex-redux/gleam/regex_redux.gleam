import gleam/int
import gleam/io
import gleam/list
import gleam/regexp
import gleam/result
import gleam/string

/// The Benchmarks Game's regex-redux variants: each matches an 8-letter
/// sequence or its reverse complement.
const variants = [
  "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
  "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct",
  "aggg[acg]aaa|ttt[cgt]ccct", "agggt[cgt]aa|tt[acg]accct",
  "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct",
]

/// `count` letters of a, c, g and t from the Benchmarks Game's generator.
fn sequence(count: Int) -> String {
  let #(_, letters) =
    int.range(from: 0, to: count, with: #(42, []), run: fn(state, _) {
      let #(seed, found) = state
      let next = { seed * 3877 + 29_573 } % 139_968
      let letter = case next * 4 / 139_968 {
        0 -> "a"
        1 -> "c"
        2 -> "g"
        _ -> "t"
      }
      #(next, [letter, ..found])
    })
  letters |> list.reverse |> string.concat
}

fn occurrences(text: String, source: String) -> Int {
  let assert Ok(pattern) = regexp.from_string(source)
  list.length(regexp.scan(pattern, text))
}

fn kernel(text: String) -> List(String) {
  let counts =
    list.map(variants, fn(source) {
      source <> " " <> int.to_string(occurrences(text, source))
    })
  let assert Ok(pattern) = regexp.from_string("a[cg]t|t[cg]a")
  let replaced = regexp.replace(pattern, text, "<>")
  list.append(counts, [int.to_string(string.length(replaced))])
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(500_000)
    [] -> 500_000
  }
  let text = sequence(count)
  let _warmup = kernel(text)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(text)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, io.println)
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
