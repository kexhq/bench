// Bun's way to use several cores: a pool of workers, each running this file.
import { availableParallelism } from "node:os";

declare var self: Worker;

const PARTS = 64;

type Bounds = [from: number, to: number];
type Found = [count: number, sum: number];

function isPrime(n: number): boolean {
  if (n < 3) return n === 2;
  if (n % 2 === 0) return false;
  for (let divisor = 3; divisor * divisor <= n; divisor += 2) {
    if (n % divisor === 0) return false;
  }
  return true;
}

// How many primes there are from `from` up to `to`, and their sum.
function primes([from, to]: Bounds): Found {
  let count = 0;
  let sum = 0;
  for (let n = from; n < to; n++) {
    if (isPrime(n)) {
      count += 1;
      sum += n;
    }
  }
  return [count, sum];
}

// Hands each worker its next part as it finishes the last.
function mapParallel(workers: Worker[], parts: Bounds[]): Promise<Found[]> {
  return new Promise((resolve) => {
    const results: Found[] = [];
    let next = 0;
    let finished = 0;
    for (const worker of workers) {
      let current = next++;
      if (current >= parts.length) break;
      worker.onmessage = (event: MessageEvent<Found>) => {
        results[current] = event.data;
        finished += 1;
        if (finished === parts.length) resolve(results);
        current = next++;
        if (current < parts.length) worker.postMessage(parts[current]);
      };
      worker.postMessage(parts[current]);
    }
  });
}

async function kernel(workers: Worker[], limit: number): Promise<number[]> {
  const width = limit / PARTS;
  const parts = Array.from({ length: PARTS }, (_, p): Bounds => [p * width, (p + 1) * width]);
  const found = await mapParallel(workers, parts);
  return [
    found.reduce((total, [count]) => total + count, 0),
    found.reduce((total, [, sum]) => total + sum, 0),
  ];
}

if (!Bun.isMainThread) {
  self.onmessage = (event: MessageEvent<Bounds>) => postMessage(primes(event.data));
} else {
  const limit = Number(process.argv[2] ?? 2000000);
  const workers = Array.from({ length: availableParallelism() }, () => new Worker(import.meta.url));
  await kernel(workers, limit);
  const started = process.hrtime.bigint();
  const results = await kernel(workers, limit);
  const elapsed = process.hrtime.bigint() - started;
  console.log(results.join("\n"));
  console.log(`bench kernel_ns=${elapsed}`);
  for (const worker of workers) worker.terminate();
}
