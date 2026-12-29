import gleam/bit_array
import gleam/int
import gleam/io
import gleam/list
import gleam/result

type Packet {
  Packet(kind: Int, id: Int, payload: BitArray)
}

fn adler32(data: BitArray, a: Int, b: Int) -> Int {
  case data {
    <<byte, rest:bytes>> -> {
      let a = { a + byte } % 65_521
      adler32(rest, a, { b + a } % 65_521)
    }
    _ -> b * 65_536 + a
  }
}

fn packet(i: Int) -> BitArray {
  let length = i * 7 % 64
  let payload =
    int.range(from: 0, to: length, with: <<>>, run: fn(bytes, j) {
      <<bytes:bits, { { i + 31 * j } % 256 }>>
    })
  let checksum = adler32(payload, 1, 0)
  <<
    { i % 3 },
    { i * 7919 }:size(32),
    length:size(16),
    payload:bits,
    checksum:size(32),
  >>
}

fn message(count: Int) -> BitArray {
  int.range(from: 0, to: count, with: <<>>, run: fn(data, i) {
    <<data:bits, packet(i):bits>>
  })
}

fn parse(data: BitArray, found: List(Packet)) -> List(Packet) {
  case data {
    <<
      kind,
      id:size(32),
      length:size(16),
      payload:bytes-size(length),
      checksum:size(32),
      rest:bytes,
    >> ->
      case adler32(payload, 1, 0) == checksum {
        True -> parse(rest, [Packet(kind:, id:, payload:), ..found])
        False -> parse(rest, found)
      }
    _ -> found
  }
}

fn kernel(data: BitArray) -> List(Int) {
  let packets = parse(data, [])
  [
    list.length(packets),
    packets |> list.map(fn(p) { p.id }) |> int.sum,
    packets
      |> list.map(fn(p) { p.kind * bit_array.byte_size(p.payload) })
      |> int.sum,
  ]
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(100_000)
    [] -> 100_000
  }
  let data = message(count)
  let _warmup = kernel(data)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(data)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
