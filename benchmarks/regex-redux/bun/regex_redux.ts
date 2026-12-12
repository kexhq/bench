// The Benchmarks Game's regex-redux variants: each matches an 8-letter
// sequence or its reverse complement.
const VARIANTS: string[] = [
  "agggtaaa|tttaccct",
  "[cgt]gggtaaa|tttaccc[acg]",
  "a[act]ggtaaa|tttacc[agt]t",
  "ag[act]gtaaa|tttac[agt]ct",
  "agg[act]taaa|ttta[agt]cct",
  "aggg[acg]aaa|ttt[cgt]ccct",
  "agggt[cgt]aa|tt[acg]accct",
  "agggta[cgt]a|t[acg]taccct",
  "agggtaa[cgt]|[acg]ttaccct",
];

// `count` letters of a, c, g and t from the Benchmarks Game's generator.
function sequence(count: number): string {
  let seed = 42;
  const letters: string[] = new Array(count);
  for (let i = 0; i < count; i++) {
    seed = (seed * 3877 + 29573) % 139968;
    letters[i] = "acgt"[Math.floor((seed * 4) / 139968)];
  }
  return letters.join("");
}

function kernel(text: string): string[] {
  const counts = VARIANTS.map((source) => `${source} ${(text.match(new RegExp(source, "g")) ?? []).length}`);
  const replaced = text.replace(/a[cg]t|t[cg]a/g, "<>");
  return [...counts, String(replaced.length)];
}

const count = Number(process.argv[2] ?? 500000);
const text = sequence(count);
kernel(text);
const started = process.hrtime.bigint();
const results = kernel(text);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
