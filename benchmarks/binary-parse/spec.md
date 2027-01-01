# binary-parse

Takes a packed binary message apart, packet by packet, and checks each
packet's checksum: what code reading network protocols and file formats
does. Each language reads bytes the way it is meant to: bit patterns in
Erlang, Elixir and Gleam, `Binary` in Kex, `unpack` in Ruby and Python,
`DataView` in JavaScript, `from_be_bytes` on slices in Rust.

## Input

One argument, `count`, the number of packets. The suite's value is in
`tools/suite.kex`. The program builds the message before the kernel, as one
binary (bytes, string or buffer), and reuses it.

Packets follow each other with nothing in between. All integers are unsigned
and big-endian. Packet `i`, for `i` from 0 to `count - 1`:

| Field | Bytes | Value |
|---|---|---|
| kind | 1 | `i mod 3` |
| id | 4 | `i · 7919` |
| length | 2 | `(i · 7) mod 64` |
| payload | `length` | byte `j` is `(i + 31 · j) mod 256` |
| checksum | 4 | the payload's Adler-32 |

Adler-32: start with `a = 1` and `b = 0`; for each byte, `a = (a + byte) mod
65521`, then `b = (b + a) mod 65521`; the checksum is `b · 65536 + a`. The
program computes it itself, byte by byte with both remainders taken at every
byte, and does not call a library's (`erlang:adler32`, `zlib`).

## Kernel

From the start of the message until none is left:

1. Read a packet's fields.
2. Compute the payload's Adler-32. When it equals the checksum the packet is
   valid; every packet is, and an entry that finds one invalid leaves it out
   of the sums.
3. Collect a packet as a record of kind, id and payload, whose payload may
   share the message's storage.

Then, over the collected packets, print their number, the sum of their ids,
and the sum of `kind · length`, one per line.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
