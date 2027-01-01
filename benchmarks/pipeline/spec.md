# pipeline

A chain of filters and maps over a list, ending in a sum: the shape most
collection code has. Each language writes it the way its own guides teach:

| Language | Written as |
|---|---|
| Kex | `filter`, `map`, `filter`, `map`, `sum` on the list |
| Erlang | one list comprehension with its filters |
| Elixir | a pipeline of `Enum` calls |
| Gleam | a pipeline of `list` calls, then `int.sum` |
| Ruby | a chain of `select`, `map` and `sum` |
| Python | generator expressions into `sum` |
| Node, Bun | a chain of array methods |
| Rust | a chain of iterator adapters |

Whether a step builds an intermediate list is up to the language: that is
what is measured.

## Input

One argument, `count`. The suite's value is in `tools/suite.kex`. Before
the kernel, the program builds the list (or array) of the integers 1 to
`count` and reuses it.

## Kernel

Over the list:

1. keep `i` where `i mod 3 ≠ 0`;
2. map `i` to `(i · i) mod 1000003`;
3. keep the even values;
4. map `x` to `x div 2`;
5. sum.

Print the sum.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
