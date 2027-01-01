// Insert, update, delete and look up on one large HashMap, changed in place.
use std::collections::HashMap;
use std::hint::black_box;
use std::time::Instant;

fn kernel(count: i64) -> [i64; 2] {
    let mut map = HashMap::new();
    for i in 0..count {
        map.insert((i * 7919) % count, i);
    }
    for i in 0..2 * count {
        if let Some(value) = map.get_mut(&((i * 31) % count)) {
            *value += i % 7;
        }
    }
    for i in 0..=(count - 1) / 3 {
        map.remove(&(i * 3));
    }
    let total = (0..count)
        .map(|i| map.get(&((i * 13) % count)).copied().unwrap_or(0))
        .sum();
    [map.len() as i64, total]
}

fn main() {
    let count: i64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(200000);
    black_box(kernel(black_box(count)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(count)));
    let elapsed = started.elapsed().as_nanos();
    println!("{}\n{}", results[0], results[1]);
    println!("bench kernel_ns={elapsed}");
}
