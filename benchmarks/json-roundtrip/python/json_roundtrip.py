import json
import sys
import time


def document(count):
    return [
        {
            "id": i,
            "name": f"item-{i}",
            "tags": [f"t{i % 7}", f"u{i % 11}"],
            "active": i % 3 == 0,
            "price": (i * 37) % 10000,
        }
        for i in range(count)
    ]


def kernel(items):
    text = json.dumps(items)
    rows = json.loads(text)
    total = sum(
        row["id"] + row["price"] + (1 if row["active"] else 0) + len(row["tags"]) + len(row["name"])
        for row in rows
    )
    return [len(rows), total]


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 50000
    items = document(count)
    kernel(items)
    started = time.perf_counter_ns()
    results = kernel(items)
    elapsed = time.perf_counter_ns() - started
    for n in results:
        print(n)
    print(f"bench kernel_ns={elapsed}")


main()
