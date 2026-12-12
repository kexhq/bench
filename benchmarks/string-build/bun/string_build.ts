// Builds a text line by line, then takes it apart again.
function kernel(count: number): number[] {
  const lines: string[] = [];
  for (let i = 0; i < count; i++) lines.push(`item-${i}:${(i * i) % 1000}`);
  const text = lines.join("\n");
  const fields = text.split("\n").map((line) => line.split(":"));
  let total = 0;
  let named = 0;
  for (const [name, n] of fields) {
    total += Number.parseInt(n, 10);
    if (name.includes("99")) named++;
  }
  return [text.length, total, named];
}

const count = Number(process.argv[2] ?? 300000);
kernel(count);
const started = process.hrtime.bigint();
const results = kernel(count);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
