// Node's way to use several cores: a pool of workers, each running this file.
import { availableParallelism } from "node:os";
import { isMainThread, parentPort, Worker } from "node:worker_threads";

const PARTS = 64;

function isPrime(n) {
  if (n < 3) return n === 2;
  if (n % 2 === 0) return false;
  for (let divisor = 3; divisor * divisor <= n; divisor += 2) {
    if (n % divisor === 0) return false;
  }
  return true;
}

// How many primes there are from `from` up to `to`, and their sum.
function primes([from, to]) {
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
function mapParallel(workers, parts) {
  return new Promise((resolve) => {
    const results = [];
    let next = 0;
    let finished = 0;
    for (const worker of workers) {
      let current = next++;
      if (current >= parts.length) break;
      worker.removeAllListeners("message");
      worker.on("message", (result) => {
        results[current] = result;
        finished += 1;
        if (finished === parts.length) resolve(results);
        current = next++;
        if (current < parts.length) worker.postMessage(parts[current]);
      });
      worker.postMessage(parts[current]);
    }
  });
}

async function kernel(workers, limit) {
  const width = limit / PARTS;
  const parts = Array.from({ length: PARTS }, (_, p) => [p * width, (p + 1) * width]);
  const found = await mapParallel(workers, parts);
  return [
    found.reduce((total, [count]) => total + count, 0),
    found.reduce((total, [, sum]) => total + sum, 0),
  ];
}

if (!isMainThread) {
  parentPort.on("message", (bounds) => parentPort.postMessage(primes(bounds)));
} else {
  const limit = Number(process.argv[2] ?? 2000000);
  const workers = Array.from({ length: availableParallelism() }, () => new Worker(new URL(import.meta.url)));
  await kernel(workers, limit);
  const started = process.hrtime.bigint();
  const results = await kernel(workers, limit);
  const elapsed = process.hrtime.bigint() - started;
  console.log(results.join("\n"));
  console.log(`bench kernel_ns=${elapsed}`);
  for (const worker of workers) worker.terminate();
}
