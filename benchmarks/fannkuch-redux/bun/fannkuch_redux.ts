// Flips the front of every permutation of 0..n-1 until 0 leads, counting
// flips. Permutations come in the Benchmarks Game's order, so the checksum
// (flips added for even-numbered permutations, subtracted for odd) matches.
function kernel(n: number): [number, number] {
  const perm1 = Array.from({ length: n }, (_, i) => i);
  const count: number[] = new Array(n).fill(0);
  let r = n;
  let index = 0;
  let checksum = 0;
  let most = 0;
  for (;;) {
    while (r !== 1) {
      count[r - 1] = r;
      r--;
    }
    const perm = perm1.slice();
    let flipped = 0;
    for (let k = perm[0]; k !== 0; k = perm[0]) {
      for (let i = 0, j = k; i < j; i++, j--) {
        const swap = perm[i];
        perm[i] = perm[j];
        perm[j] = swap;
      }
      flipped++;
    }
    if (flipped > most) most = flipped;
    checksum += index % 2 === 0 ? flipped : -flipped;
    for (;;) {
      if (r === n) return [checksum, most];
      perm1.splice(r, 0, perm1.shift()!);
      count[r]--;
      if (count[r] > 0) break;
      r++;
    }
    index++;
  }
}

const n = Number(process.argv[2] ?? 10);
kernel(n);
const started = process.hrtime.bigint();
const [checksum, most] = kernel(n);
const elapsed = process.hrtime.bigint() - started;
console.log(checksum);
console.log(`Pfannkuchen(${n}) = ${most}`);
console.log(`bench kernel_ns=${elapsed}`);
