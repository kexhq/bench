// The spectral norm of the infinite matrix A, truncated to n×n, by the power
// method: ten rounds of multiplying by AᵀA.
function entry(i: number, j: number): number {
  return 1.0 / (((i + j) * (i + j + 1)) / 2 + i + 1);
}

// The product with a matrix given by its entries; each row's sum runs over j
// in order, as the spec fixes.
function multiply(u: number[], matrix: (i: number, j: number) => number): number[] {
  return u.map((_, i) => {
    let sum = 0.0;
    for (let j = 0; j < u.length; j++) sum += matrix(i, j) * u[j];
    return sum;
  });
}

function timesAtA(u: number[]): number[] {
  const product = multiply(u, entry);
  return multiply(product, (i, j) => entry(j, i));
}

function dot(a: number[], b: number[]): number {
  let sum = 0.0;
  for (let i = 0; i < a.length; i++) sum += a[i] * b[i];
  return sum;
}

function kernel(n: number): number {
  let u: number[] = new Array(n).fill(1.0);
  let v = u;
  for (let round = 0; round < 10; round++) {
    v = timesAtA(u);
    u = timesAtA(v);
  }
  return Math.sqrt(dot(u, v) / dot(v, v));
}

const n = Number(process.argv[2] ?? 1000);
kernel(n);
const started = process.hrtime.bigint();
const norm = kernel(n);
const elapsed = process.hrtime.bigint() - started;
console.log(norm.toFixed(9));
console.log(`bench kernel_ns=${elapsed}`);
