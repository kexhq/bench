// JavaScript's standard lightweight concurrency: an async function per
// worker, awaiting a promise-based inbox. The language has no channel, so
// the smallest one is written here.
const RING: number = 503;
const STOP: number = -1;

class Inbox {
  items: number[];
  waiting: ((value: number) => void) | null;

  constructor() {
    this.items = [];
    this.waiting = null;
  }

  send(value: number): void {
    if (this.waiting) {
      const resolve = this.waiting;
      this.waiting = null;
      resolve(value);
    } else {
      this.items.push(value);
    }
  }

  receive(): Promise<number> {
    if (this.items.length > 0) return Promise.resolve(this.items.shift());
    return new Promise<number>((resolve) => { this.waiting = resolve; });
  }
}

async function kernel(hops: number): Promise<number> {
  const inboxes = Array.from({ length: RING }, () => new Inbox());
  let finish: (id: number) => void = () => {};
  const done = new Promise<number>((resolve) => { finish = resolve; });
  const workers = inboxes.map(async (inbox, i) => {
    const following = inboxes[(i + 1) % RING];
    for (;;) {
      const token = await inbox.receive();
      if (token === STOP) return;
      if (token === 0) {
        finish(i + 1);
        return;
      }
      following.send(token - 1);
    }
  });
  inboxes[0].send(hops);
  const finisher = await done;
  for (const inbox of inboxes) inbox.send(STOP);
  await Promise.all(workers);
  return finisher;
}

const hops = Number(process.argv[2] ?? 500000);
await kernel(hops);
const started = process.hrtime.bigint();
const finisher = await kernel(hops);
const elapsed = process.hrtime.bigint() - started;
console.log(finisher);
console.log(`bench kernel_ns=${elapsed}`);
