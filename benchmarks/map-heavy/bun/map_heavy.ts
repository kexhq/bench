// Insert, update, delete and look up on one large Map, changed in place.
function kernel(count: number): number[] {
  const map = new Map<number, number>();
  for (let i = 0; i < count; i++) map.set((i * 7919) % count, i);
  for (let i = 0; i < 2 * count; i++) {
    const key = (i * 31) % count;
    map.set(key, map.get(key)! + (i % 7));
  }
  for (let i = 0; i <= Math.floor((count - 1) / 3); i++) map.delete(i * 3);
  let total = 0;
  for (let i = 0; i < count; i++) total += map.get((i * 13) % count) ?? 0;
  return [map.size, total];
}

const count = Number(process.argv[2] ?? 200000);
kernel(count);
const started = process.hrtime.bigint();
const results = kernel(count);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
