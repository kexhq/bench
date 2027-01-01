// The Benchmarks Game's regex-redux variants, on the regex crate: each matches
// an 8-letter sequence or its reverse complement.
use regex::Regex;
use std::hint::black_box;
use std::time::Instant;

const VARIANTS: [&str; 9] = [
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
fn sequence(count: usize) -> String {
    let mut seed = 42;
    (0..count)
        .map(|_| {
            seed = (seed * 3877 + 29573) % 139968;
            char::from(b"acgt"[seed * 4 / 139968])
        })
        .collect()
}

fn regex(source: &str) -> Regex {
    Regex::new(source).expect("the pattern compiles")
}

fn kernel(text: &str) -> Vec<String> {
    let mut results: Vec<String> = VARIANTS
        .iter()
        .map(|source| format!("{source} {}", regex(source).find_iter(text).count()))
        .collect();
    let replaced = regex("a[cg]t|t[cg]a").replace_all(text, "<>");
    results.push(replaced.len().to_string());
    results
}

fn main() {
    let count: usize = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(500000);
    let text = sequence(count);
    black_box(kernel(black_box(&text)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(&text)));
    let elapsed = started.elapsed().as_nanos();
    println!("{}", results.join("\n"));
    println!("bench kernel_ns={elapsed}");
}
