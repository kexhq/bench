# json-roundtrip

Serialises a document to JSON text, parses it back, and reads every value:
a test of each runtime's built-in JSON and of building and walking nested
data. Every language uses the JSON support it ships with and nothing else, except
Rust, which ships none and uses `serde_json`, reading into a struct.

## Input

One argument, `count`, the number of objects. The suite's value is in
`tools/suite.kex`.

## Document

An array of `count` objects. Object `i`, for `i` from 0 to `count - 1`:

| Key | Value |
|---|---|
| `id` | `i` |
| `name` | `"item-<i>"` |
| `tags` | `["t<i mod 7>", "u<i mod 11>"]` |
| `active` | `true` when `i mod 3 = 0`, else `false` |
| `price` | `(i * 37) mod 10000` |

The program builds it before the kernel, in the data structure the language
would use for it (records, maps, dicts or objects), and reuses it.

## Kernel

1. Render the document as JSON text, with the language's usual call and its
   default formatting.
2. Parse that text back.
3. Over the parsed objects, sum `id + price + (1 if active else 0) +
   length(tags) + length(name)`.

Print the number of parsed objects, then the sum, one per line.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
