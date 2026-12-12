# Python's standard lightweight concurrency: an asyncio task per worker, an
# asyncio.Queue as each worker's inbox.
import asyncio
import sys
import time

RING = 503


async def ring(hops):
    inboxes = [asyncio.Queue() for _ in range(RING)]
    done = asyncio.get_running_loop().create_future()

    async def worker(inbox, following, ident):
        while True:
            token = await inbox.get()
            if token == 0:
                done.set_result(ident)
                return
            following.put_nowait(token - 1)

    workers = [
        asyncio.create_task(worker(inboxes[i], inboxes[(i + 1) % RING], i + 1))
        for i in range(RING)
    ]
    inboxes[0].put_nowait(hops)
    finisher = await done
    for task in workers:
        task.cancel()
    await asyncio.gather(*workers, return_exceptions=True)
    return finisher


def kernel(hops):
    return asyncio.run(ring(hops))


def main():
    hops = int(sys.argv[1]) if len(sys.argv) > 1 else 500000
    kernel(hops)
    started = time.perf_counter_ns()
    finisher = kernel(hops)
    elapsed = time.perf_counter_ns() - started
    print(finisher)
    print(f"bench kernel_ns={elapsed}")


main()
