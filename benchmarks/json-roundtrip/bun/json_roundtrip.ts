interface Item {
  id: number;
  name: string;
  tags: string[];
  active: boolean;
  price: number;
}

function documentOf(count: number): Item[] {
  const items: Item[] = [];
  for (let i = 0; i < count; i++) {
    items.push({
      id: i,
      name: `item-${i}`,
      tags: [`t${i % 7}`, `u${i % 11}`],
      active: i % 3 === 0,
      price: (i * 37) % 10000,
    });
  }
  return items;
}

function kernel(items: Item[]): number[] {
  const text = JSON.stringify(items);
  const rows: Item[] = JSON.parse(text);
  let sum = 0;
  for (const row of rows) {
    sum += row.id + row.price + (row.active ? 1 : 0) + row.tags.length + row.name.length;
  }
  return [rows.length, sum];
}

const count = Number(process.argv[2] ?? 50000);
const items = documentOf(count);
kernel(items);
const started = process.hrtime.bigint();
const results = kernel(items);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
