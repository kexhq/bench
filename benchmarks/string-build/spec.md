# string-build

Builds a large text from many small pieces, then splits it apart and reads
it back: string formatting, joining, splitting, substring search and
integer parsing, with each language's standard strings.

## Input

One argument, `count`. The suite's value is in `tools/suite.kex`.

## Kernel

1. Build the text: line `i`, for `i` from 0 to `count − 1`, is
   `item-<i>:<(i · i) mod 1000>`. Join the lines with `\n` (none after the
   last).
2. Split the text on `\n`, and each line on `:` into a name and a number.
3. Sum the numbers, and count the names that contain `99`.

Print the text's length (it is ASCII, so bytes and characters agree), the
sum, and the count, one per line.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
