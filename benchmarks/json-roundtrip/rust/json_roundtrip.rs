// serde_json, Rust's usual JSON, with the document as a struct.
use serde::{Deserialize, Serialize};
use std::hint::black_box;
use std::time::Instant;

#[derive(Serialize, Deserialize)]
struct Item {
    id: u64,
    name: String,
    tags: Vec<String>,
    active: bool,
    price: u64,
}

fn document(count: u64) -> Vec<Item> {
    (0..count)
        .map(|i| Item {
            id: i,
            name: format!("item-{i}"),
            tags: vec![format!("t{}", i % 7), format!("u{}", i % 11)],
            active: i % 3 == 0,
            price: (i * 37) % 10000,
        })
        .collect()
}

fn kernel(items: &[Item]) -> [u64; 2] {
    let text = serde_json::to_string(items).expect("the document renders");
    let rows: Vec<Item> = serde_json::from_str(&text).expect("the text parses");
    let total = rows
        .iter()
        .map(|row| {
            row.id + row.price + u64::from(row.active) + (row.tags.len() + row.name.len()) as u64
        })
        .sum();
    [rows.len() as u64, total]
}

fn main() {
    let count: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(50000);
    let items = document(count);
    black_box(kernel(black_box(&items)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(&items)));
    let elapsed = started.elapsed().as_nanos();
    for n in results {
        println!("{n}");
    }
    println!("bench kernel_ns={elapsed}");
}
