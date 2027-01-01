// Flips the front of every permutation of 0..n-1 until 0 leads, counting
// flips. Permutations come in the Benchmarks Game's order, so the checksum
// (flips added for even-numbered permutations, subtracted for odd) matches.
use std::hint::black_box;
use std::time::Instant;

fn kernel(n: usize) -> (i64, i64) {
    let mut perm1: Vec<usize> = (0..n).collect();
    let mut perm = perm1.clone();
    let mut count = vec![0; n];
    let mut r = n;
    let mut even = true;
    let mut checksum = 0;
    let mut most = 0;
    loop {
        while r != 1 {
            count[r - 1] = r;
            r -= 1;
        }
        perm.copy_from_slice(&perm1);
        let mut flipped = 0;
        while perm[0] != 0 {
            let first = perm[0];
            perm[..=first].reverse();
            flipped += 1;
        }
        most = most.max(flipped);
        checksum += if even { flipped } else { -flipped };
        loop {
            if r == n {
                return (checksum, most);
            }
            perm1[..=r].rotate_left(1);
            count[r] -= 1;
            if count[r] > 0 {
                break;
            }
            r += 1;
        }
        even = !even;
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(10);
    black_box(kernel(black_box(n)));
    let started = Instant::now();
    let (checksum, most) = black_box(kernel(black_box(n)));
    let elapsed = started.elapsed().as_nanos();
    println!("{checksum}");
    println!("Pfannkuchen({n}) = {most}");
    println!("bench kernel_ns={elapsed}");
}
