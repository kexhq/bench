# Builds a text line by line, then takes it apart again.
import sys
import time


def kernel(count):
    text = "\n".join(f"item-{i}:{(i * i) % 1000}" for i in range(count))
    fields = [line.split(":") for line in text.split("\n")]
    total = sum(int(n) for _, n in fields)
    named = sum(1 for name, _ in fields if "99" in name)
    return [len(text), total, named]


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 300000
    kernel(count)
    started = time.perf_counter_ns()
    results = kernel(count)
    elapsed = time.perf_counter_ns() - started
    for n in results:
        print(n)
    print(f"bench kernel_ns={elapsed}")


main()
