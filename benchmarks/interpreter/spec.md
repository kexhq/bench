# interpreter

Runs two small recursive programs in a tree-walking interpreter: branching
on what kind of node a value is, small records, and a small map per call.
It is the shape of compilers, template engines and rule engines, and in the
typed languages it is variants and `match` from end to end.

## Input

One argument, `n`. The suite's value is in `tools/suite.kex`.

## Language

An expression is one of:

| Expression | Value |
|---|---|
| `Number(value)` | `value` |
| `Variable(name)` | what the environment holds under `name` |
| `Add(a, b)`, `Subtract(a, b)`, `Remainder(a, b)` | the arithmetic, on integers |
| `Less(a, b)` | 1 when `a < b`, else 0 |
| `If(condition, then, else)` | `then` when `condition` is not 0, else `else`; only that branch is evaluated |
| `Call(name, arguments)` | the function `name`'s body, in a new environment holding only its parameters, bound to the arguments |

Operands and arguments are evaluated left to right. Each is its own variant,
record or class, as the language's users would write a syntax tree, and
evaluating one branches on which it is (`match` or `case` on the variant; a
method per class in Ruby, Python and JavaScript). An expression is not
compiled to anything else first.

A function is a list of parameter names and a body. Functions are in a map
from name to function, and an environment is a map from name to integer,
both the language's standard map with string keys. Looking a name up happens
each time it is evaluated: no resolving names to positions first. C has no
standard map: its entry searches small arrays of names and values.

## Programs

Built before the kernel:

```
fib(n)    = if n < 2 then n else fib(n - 1) + fib(n - 2)
gcd(a, b) = if b then gcd(b, a % b) else a
```

## Kernel

1. Evaluate `Call("fib", [Number(n)])`.
2. For `i` from 1 to `1000 · n`, evaluate `Call("gcd", [Number(i),
   Number(360360)])`, and sum the results.

Print the two results, one per line.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
