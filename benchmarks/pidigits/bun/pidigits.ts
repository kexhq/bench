// The digits of pi from the unbounded spigot (Gibbons), on BigInt.
function kernel(count: number): number[] {
  const digits: number[] = [];
  let k = 0n;
  let acc = 0n;
  let den = 1n;
  let num = 1n;
  while (digits.length < count) {
    k += 1n;
    const odd = k * 2n + 1n;
    acc = (acc + num * 2n) * odd;
    den *= odd;
    num *= k;
    if (num > acc) continue;
    const digit = (num * 3n + acc) / den;
    if (digit !== (num * 4n + acc) / den) continue;
    digits.push(Number(digit));
    acc = (acc - den * digit) * 10n;
    num *= 10n;
  }
  return digits;
}

const count = Number(process.argv[2] ?? 5000);
kernel(count);
const started = process.hrtime.bigint();
const digits = kernel(count);
const elapsed = process.hrtime.bigint() - started;
console.log(digits.slice(-10).join(""));
console.log(digits.reduce((sum, d) => sum + d, 0));
console.log(`bench kernel_ns=${elapsed}`);
