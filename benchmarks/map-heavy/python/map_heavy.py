# Insert, update, delete and look up on one large dict, changed in place.
import sys
import time


def kernel(count):
    table = {}
    for i in range(count):
        table[(i * 7919) % count] = i
    for i in range(2 * count):
        table[(i * 31) % count] += i % 7
    for i in range((count - 1) // 3 + 1):
        del table[i * 3]
    total = 0
    for i in range(count):
        total += table.get((i * 13) % count, 0)
    return [len(table), total]


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 200000
    kernel(count)
    started = time.perf_counter_ns()
    results = kernel(count)
    elapsed = time.perf_counter_ns() - started
    for n in results:
        print(n)
    print(f"bench kernel_ns={elapsed}")


main()
