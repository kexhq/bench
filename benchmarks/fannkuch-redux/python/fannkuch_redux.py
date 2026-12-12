# Flips the front of every permutation of 0..n-1 until 0 leads, counting
# flips. Permutations come in the Benchmarks Game's order, so the checksum
# (flips added for even-numbered permutations, subtracted for odd) matches.
import sys
import time


def kernel(n):
    perm1 = list(range(n))
    count = [0] * n
    r = n
    index = checksum = most = 0
    while True:
        while r != 1:
            count[r - 1] = r
            r -= 1
        perm = perm1[:]
        flipped = 0
        k = perm[0]
        while k != 0:
            perm[: k + 1] = perm[k::-1]
            flipped += 1
            k = perm[0]
        most = max(most, flipped)
        checksum += flipped if index % 2 == 0 else -flipped
        while True:
            if r == n:
                return checksum, most
            perm1.insert(r, perm1.pop(0))
            count[r] -= 1
            if count[r] > 0:
                break
            r += 1
        index += 1


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 10
    kernel(n)
    started = time.perf_counter_ns()
    checksum, most = kernel(n)
    elapsed = time.perf_counter_ns() - started
    print(checksum)
    print(f"Pfannkuchen({n}) = {most}")
    print(f"bench kernel_ns={elapsed}")


main()
