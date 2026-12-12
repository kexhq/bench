class Node {
  left: Node | null;
  right: Node | null;

  constructor(left: Node | null, right: Node | null) {
    this.left = left;
    this.right = right;
  }
}

function build(depth: number): Node {
  if (depth === 0) return new Node(null, null);
  return new Node(build(depth - 1), build(depth - 1));
}

function check(node: Node): number {
  if (node.left === null) return 1;
  return 1 + check(node.left) + check(node.right!);
}

function kernel(n: number): string[] {
  const maxDepth = Math.max(6, n);
  const stretch = maxDepth + 1;
  const lines: string[] = [`stretch tree of depth ${stretch}\t check: ${check(build(stretch))}`];
  const longLived = build(maxDepth);

  for (let depth = 4; depth <= maxDepth; depth += 2) {
    const iterations = 2 ** (maxDepth - depth + 4);
    let sum = 0;
    for (let i = 0; i < iterations; i++) sum += check(build(depth));
    lines.push(`${iterations}\t trees of depth ${depth}\t check: ${sum}`);
  }

  lines.push(`long lived tree of depth ${maxDepth}\t check: ${check(longLived)}`);
  return lines;
}

const n = Number(process.argv[2] ?? 16);
kernel(n);
const started = process.hrtime.bigint();
const lines = kernel(n);
const elapsed = process.hrtime.bigint() - started;
console.log(lines.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
