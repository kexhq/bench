// A chain of array methods, as JavaScript code is written.
function kernel(numbers: number[]): number {
  return numbers
    .filter((i) => i % 3 !== 0)
    .map((i) => (i * i) % 1000003)
    .filter((x) => x % 2 === 0)
    .map((x) => Math.floor(x / 2))
    .reduce((sum, x) => sum + x, 0);
}

const count = Number(process.argv[2] ?? 5000000);
const numbers = Array.from({ length: count }, (_, i) => i + 1);
kernel(numbers);
const started = process.hrtime.bigint();
const total = kernel(numbers);
const elapsed = process.hrtime.bigint() - started;
console.log(total);
console.log(`bench kernel_ns=${elapsed}`);
