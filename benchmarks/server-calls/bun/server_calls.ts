// JavaScript's standard lightweight concurrency: an async function for the
// server and for each client. The language has no channel, so the smallest
// inbox is written here. A request carries its client's `resolve`.
const CLIENTS = 50;

type Request =
  | { kind: "add"; amount: number; reply: (value: number) => void }
  | { kind: "total"; reply: (value: number) => void }
  | { kind: "stop" };

class Inbox {
  items: Request[] = [];
  waiting: ((request: Request) => void) | null = null;

  send(request: Request): void {
    if (this.waiting) {
      const resolve = this.waiting;
      this.waiting = null;
      resolve(request);
    } else {
      this.items.push(request);
    }
  }

  receive(): Promise<Request> {
    if (this.items.length > 0) return Promise.resolve(this.items.shift()!);
    return new Promise((resolve) => { this.waiting = resolve; });
  }
}

class Tally {
  inbox = new Inbox();
  count = 0;
  total = 0;

  async serve(): Promise<void> {
    for (;;) {
      const request = await this.inbox.receive();
      switch (request.kind) {
        case "add":
          this.count += 1;
          this.total += request.amount;
          request.reply(this.count);
          break;
        case "total":
          request.reply(this.total);
          break;
        case "stop":
          return;
      }
    }
  }

  add(amount: number): Promise<number> {
    return new Promise((reply) => this.inbox.send({ kind: "add", amount, reply }));
  }

  askTotal(): Promise<number> {
    return new Promise((reply) => this.inbox.send({ kind: "total", reply }));
  }
}

async function client(tally: Tally, amount: number, calls: number): Promise<number> {
  let sum = 0;
  for (let i = 0; i < calls; i++) sum += await tally.add(amount);
  return sum;
}

async function kernel(calls: number): Promise<number[]> {
  const tally = new Tally();
  const serving = tally.serve();
  const clients = Array.from({ length: CLIENTS }, (_, i) => client(tally, i + 1, calls));
  const answered = (await Promise.all(clients)).reduce((sum, n) => sum + n, 0);
  const total = await tally.askTotal();
  tally.inbox.send({ kind: "stop" });
  await serving;
  return [answered, total];
}

const calls = Number(process.argv[2] ?? 4000);
await kernel(calls);
const started = process.hrtime.bigint();
const results = await kernel(calls);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
