# startup

Start the runtime, print one line, stop: what starting a program costs,
which is what someone running a command-line tool waits for. Reported on its
own, by **process time** (from starting the command to its exit), since
there is no kernel to time.

## Input

One argument, a name. The suite's value is in `tools/suite.kex`.

## Program

Print `hello <name>`, then `bench kernel_ns=0`, and exit. Each language
starts the way its users start a program: the BEAM languages with their
modules compiled ahead (`erl` for Kex, Erlang and Gleam, `elixir` for Elixir),
C, Rust and Haskell as executables, the others from source with their usual
command.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
