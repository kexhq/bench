# The spectral norm of the infinite matrix A, truncated to n×n, by the power
# method: ten rounds of multiplying by AᵀA.
import math
import sys
import time


def entry(i, j):
    return 1.0 / ((i + j) * (i + j + 1) // 2 + i + 1)


def multiply(u, matrix):
    """The product with a matrix given by its entries; each row's sum runs
    over j in order, as the spec fixes."""
    result = []
    for i in range(len(u)):
        total = 0.0
        for j, x in enumerate(u):
            total += matrix(i, j) * x
        result.append(total)
    return result


def times_ata(u):
    product = multiply(u, entry)
    return multiply(product, lambda i, j: entry(j, i))


def dot(a, b):
    total = 0.0
    for x, y in zip(a, b):
        total += x * y
    return total


def kernel(n):
    u = [1.0] * n
    v = u
    for _ in range(10):
        v = times_ata(u)
        u = times_ata(v)
    return math.sqrt(dot(u, v) / dot(v, v))


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    kernel(n)
    started = time.perf_counter_ns()
    norm = kernel(n)
    elapsed = time.perf_counter_ns() - started
    print(f"{norm:.9f}")
    print(f"bench kernel_ns={elapsed}")


main()
