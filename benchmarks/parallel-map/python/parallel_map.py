# Python's standard way to use several cores: a pool of processes. Threads
# would take turns, as only one runs Python code at a time.
import sys
import time
from concurrent.futures import ProcessPoolExecutor

PARTS = 64


def is_prime(n):
    if n < 3:
        return n == 2
    if n % 2 == 0:
        return False
    divisor = 3
    while divisor * divisor <= n:
        if n % divisor == 0:
            return False
        divisor += 2
    return True


def primes(bounds):
    """How many primes there are from the first bound up to the second, and their sum."""
    count = 0
    total = 0
    for n in range(*bounds):
        if is_prime(n):
            count += 1
            total += n
    return count, total


def kernel(pool, limit):
    width = limit // PARTS
    parts = [(p * width, (p + 1) * width) for p in range(PARTS)]
    counts, sums = zip(*pool.map(primes, parts))
    return [sum(counts), sum(sums)]


def main():
    limit = int(sys.argv[1]) if len(sys.argv) > 1 else 2000000
    with ProcessPoolExecutor() as pool:
        kernel(pool, limit)
        started = time.perf_counter_ns()
        results = kernel(pool, limit)
        elapsed = time.perf_counter_ns() - started
    print(*results, sep="\n")
    print(f"bench kernel_ns={elapsed}")


if __name__ == "__main__":
    main()
