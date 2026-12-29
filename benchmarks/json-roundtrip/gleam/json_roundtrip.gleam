import gleam/dynamic/decode
import gleam/int
import gleam/io
import gleam/json.{type Json}
import gleam/list
import gleam/result
import gleam/string

type Item {
  Item(id: Int, name: String, tags: List(String), active: Bool, price: Int)
}

fn document(count: Int) -> List(Item) {
  int.range(from: count - 1, to: -1, with: [], run: fn(items, i) {
    let item =
      Item(
        id: i,
        name: "item-" <> int.to_string(i),
        tags: ["t" <> int.to_string(i % 7), "u" <> int.to_string(i % 11)],
        active: i % 3 == 0,
        price: i * 37 % 10_000,
      )
    [item, ..items]
  })
}

fn item_to_json(item: Item) -> Json {
  json.object([
    #("id", json.int(item.id)),
    #("name", json.string(item.name)),
    #("tags", json.array(item.tags, json.string)),
    #("active", json.bool(item.active)),
    #("price", json.int(item.price)),
  ])
}

fn item_decoder() -> decode.Decoder(Item) {
  use id <- decode.field("id", decode.int)
  use name <- decode.field("name", decode.string)
  use tags <- decode.field("tags", decode.list(decode.string))
  use active <- decode.field("active", decode.bool)
  use price <- decode.field("price", decode.int)
  decode.success(Item(id:, name:, tags:, active:, price:))
}

fn weigh(item: Item) -> Int {
  let active = case item.active {
    True -> 1
    False -> 0
  }
  item.id
  + item.price
  + active
  + list.length(item.tags)
  + string.length(item.name)
}

fn kernel(items: List(Item)) -> List(Int) {
  let text = json.to_string(json.array(items, item_to_json))
  let assert Ok(rows) = json.parse(text, decode.list(item_decoder()))
  [list.length(rows), list.fold(rows, 0, fn(sum, row) { sum + weigh(row) })]
}

pub fn main(args: List(String)) -> Nil {
  let count = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(50_000)
    [] -> 50_000
  }
  let items = document(count)
  let _warmup = kernel(items)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(items)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
