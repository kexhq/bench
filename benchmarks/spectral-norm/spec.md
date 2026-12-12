# spectral-norm

The spectral norm of an infinite matrix, truncated to `n × n`, by the power
method: float arithmetic in nested loops, with the matrix computed rather
than stored. The Benchmarks Game's algorithm.

## Input

One argument, `n`. The suite's value is in `tools/suite.kex`.

## Kernel

`A(i, j) = 1 / ((i + j)(i + j + 1) / 2 + i + 1)`, with `i` and `j` from 0.
`(Au)ᵢ = Σⱼ A(i, j) · uⱼ`, summed over `j` in increasing order;
`(Aᵀu)ᵢ = Σⱼ A(j, i) · uⱼ`, likewise.

1. `u` is `n` ones.
2. Ten times: `v = Aᵀ(A u)`, then `u = Aᵀ(A v)`.
3. The answer is `√(Σ uᵢvᵢ / Σ vᵢvᵢ)`, each sum over `i` in increasing
   order.

Print the answer with nine digits after the decimal point.

The program runs the kernel once untimed (the warmup), then once timed,
prints the timed run's output, then `bench kernel_ns=<nanoseconds>` from the
language's monotonic clock.

## Expected output

`expected.txt` holds the output for the suite's input. The runner rejects a
run whose output differs.
