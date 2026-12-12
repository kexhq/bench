# The Benchmarks Game's regex-redux variants: each matches an 8-letter
# sequence or its reverse complement.
import re
import sys
import time

VARIANTS = [
    "agggtaaa|tttaccct",
    "[cgt]gggtaaa|tttaccc[acg]",
    "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct",
    "agg[act]taaa|ttta[agt]cct",
    "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct",
    "agggta[cgt]a|t[acg]taccct",
    "agggtaa[cgt]|[acg]ttaccct",
]


def sequence(count):
    """`count` letters of a, c, g and t from the Benchmarks Game's generator."""
    seed = 42
    letters = []
    for _ in range(count):
        seed = (seed * 3877 + 29573) % 139968
        letters.append("acgt"[seed * 4 // 139968])
    return "".join(letters)


def kernel(text):
    counts = [f"{source} {len(re.findall(source, text))}" for source in VARIANTS]
    replaced = re.sub("a[cg]t|t[cg]a", "<>", text)
    return counts + [str(len(replaced))]


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 500000
    text = sequence(count)
    kernel(text)
    started = time.perf_counter_ns()
    results = kernel(text)
    elapsed = time.perf_counter_ns() - started
    for line in results:
        print(line)
    print(f"bench kernel_ns={elapsed}")


main()
