# The digits of pi from the unbounded spigot (Gibbons), on Python's built-in
# arbitrary-precision int.
import sys
import time


def kernel(count):
    digits = []
    k, acc, den, num = 0, 0, 1, 1
    while len(digits) < count:
        k += 1
        odd = k * 2 + 1
        acc = (acc + num * 2) * odd
        den *= odd
        num *= k
        if num > acc:
            continue
        digit = (num * 3 + acc) // den
        if digit != (num * 4 + acc) // den:
            continue
        digits.append(digit)
        acc = (acc - den * digit) * 10
        num *= 10
    return digits


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 5000
    kernel(count)
    started = time.perf_counter_ns()
    digits = kernel(count)
    elapsed = time.perf_counter_ns() - started
    print("".join(str(d) for d in digits[-10:]))
    print(sum(digits))
    print(f"bench kernel_ns={elapsed}")


main()
