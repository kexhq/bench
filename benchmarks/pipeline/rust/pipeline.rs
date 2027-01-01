// A chain of iterator adapters, as Rust code is written.
use std::hint::black_box;
use std::time::Instant;

fn kernel(numbers: &[i64]) -> i64 {
    numbers
        .iter()
        .filter(|&i| i % 3 != 0)
        .map(|i| (i * i) % 1000003)
        .filter(|x| x % 2 == 0)
        .map(|x| x / 2)
        .sum()
}

fn main() {
    let count: i64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(5000000);
    let numbers: Vec<i64> = (1..=count).collect();
    black_box(kernel(black_box(&numbers)));
    let started = Instant::now();
    let total = black_box(kernel(black_box(&numbers)));
    let elapsed = started.elapsed().as_nanos();
    println!("{total}");
    println!("bench kernel_ns={elapsed}");
}
