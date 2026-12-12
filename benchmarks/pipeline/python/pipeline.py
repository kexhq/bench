# Generator expressions, as Python code is written: lazy, so no step builds
# a list.
import sys
import time


def kernel(numbers):
    squares = ((i * i) % 1000003 for i in numbers if i % 3 != 0)
    return sum(x // 2 for x in squares if x % 2 == 0)


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 5000000
    numbers = list(range(1, count + 1))
    kernel(numbers)
    started = time.perf_counter_ns()
    total = kernel(numbers)
    elapsed = time.perf_counter_ns() - started
    print(total)
    print(f"bench kernel_ns={elapsed}")


main()
