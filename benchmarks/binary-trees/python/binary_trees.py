import sys
import time


class Node:
    __slots__ = ("left", "right")

    def __init__(self, left, right):
        self.left = left
        self.right = right


def build(depth):
    if depth == 0:
        return Node(None, None)
    return Node(build(depth - 1), build(depth - 1))


def check(node):
    if node.left is None:
        return 1
    return 1 + check(node.left) + check(node.right)


def kernel(n):
    max_depth = max(6, n)
    stretch = max_depth + 1
    lines = [f"stretch tree of depth {stretch}\t check: {check(build(stretch))}"]
    long_lived = build(max_depth)

    for depth in range(4, max_depth + 1, 2):
        iterations = 2 ** (max_depth - depth + 4)
        total = sum(check(build(depth)) for _ in range(iterations))
        lines.append(f"{iterations}\t trees of depth {depth}\t check: {total}")

    lines.append(f"long lived tree of depth {max_depth}\t check: {check(long_lived)}")
    return lines


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 16
    kernel(n)
    started = time.perf_counter_ns()
    lines = kernel(n)
    elapsed = time.perf_counter_ns() - started
    print("\n".join(lines))
    print(f"bench kernel_ns={elapsed}")


main()
