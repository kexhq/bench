# Python's standard lightweight concurrency: an asyncio task for the server
# and for each client. A request carries the future its client awaits.
import asyncio
import sys
import time

CLIENTS = 50


class Tally:
    def __init__(self):
        self.requests = asyncio.Queue()
        self.count = 0
        self.total = 0
        self.task = asyncio.create_task(self.serve())

    async def serve(self):
        while True:
            kind, amount, reply = await self.requests.get()
            if kind == "add":
                self.count += 1
                self.total += amount
                reply.set_result(self.count)
            elif kind == "total":
                reply.set_result(self.total)
            else:
                return

    def call(self, kind, amount=0):
        reply = asyncio.get_running_loop().create_future()
        self.requests.put_nowait((kind, amount, reply))
        return reply

    async def stop(self):
        self.requests.put_nowait(("stop", 0, None))
        await self.task


async def client(tally, amount, calls):
    answered = 0
    for _ in range(calls):
        answered += await tally.call("add", amount)
    return answered


async def serve_clients(calls):
    tally = Tally()
    sums = await asyncio.gather(*(client(tally, i, calls) for i in range(1, CLIENTS + 1)))
    total = await tally.call("total")
    await tally.stop()
    return [sum(sums), total]


def kernel(calls):
    return asyncio.run(serve_clients(calls))


def main():
    calls = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
    kernel(calls)
    started = time.perf_counter_ns()
    results = kernel(calls)
    elapsed = time.perf_counter_ns() - started
    print(*results, sep="\n")
    print(f"bench kernel_ns={elapsed}")


main()
