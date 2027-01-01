// Builds a text line by line, then takes it apart again.
use std::hint::black_box;
use std::time::Instant;

fn kernel(count: u64) -> [u64; 3] {
    let lines: Vec<String> = (0..count)
        .map(|i| format!("item-{}:{}", i, (i * i) % 1000))
        .collect();
    let text = lines.join("\n");
    let mut total = 0;
    let mut named = 0;
    for (name, number) in text.split('\n').filter_map(|line| line.split_once(':')) {
        total += number.parse::<u64>().unwrap_or(0);
        if name.contains("99") {
            named += 1;
        }
    }
    [text.len() as u64, total, named]
}

fn main() {
    let count: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(300000);
    black_box(kernel(black_box(count)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(count)));
    let elapsed = started.elapsed().as_nanos();
    for n in results {
        println!("{n}");
    }
    println!("bench kernel_ns={elapsed}");
}
