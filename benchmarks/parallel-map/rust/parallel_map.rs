// A scoped thread per part, which the operating system spreads over the cores.
use std::hint::black_box;
use std::ops::Range;
use std::thread;
use std::time::Instant;

const PARTS: u64 = 64;

fn is_prime(n: u64) -> bool {
    if n < 3 {
        return n == 2;
    }
    if n % 2 == 0 {
        return false;
    }
    let mut divisor = 3;
    while divisor * divisor <= n {
        if n % divisor == 0 {
            return false;
        }
        divisor += 2;
    }
    true
}

// How many primes there are in `range`, and their sum.
fn primes(range: Range<u64>) -> (u64, u64) {
    range
        .filter(|&n| is_prime(n))
        .fold((0, 0), |(count, sum), n| (count + 1, sum + n))
}

fn kernel(limit: u64) -> [u64; 2] {
    let width = limit / PARTS;
    thread::scope(|scope| {
        let parts: Vec<_> = (0..PARTS)
            .map(|p| scope.spawn(move || primes(p * width..(p + 1) * width)))
            .collect();
        parts
            .into_iter()
            .map(|part| part.join().expect("a part panicked"))
            .fold([0, 0], |[counts, sums], (count, sum)| [counts + count, sums + sum])
    })
}

fn main() {
    let limit: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(2000000);
    black_box(kernel(black_box(limit)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(limit)));
    let elapsed = started.elapsed().as_nanos();
    for n in results {
        println!("{n}");
    }
    println!("bench kernel_ns={elapsed}");
}
