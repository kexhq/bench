// The spectral norm of the infinite matrix A, truncated to n×n, by the power
// method: ten rounds of multiplying by AᵀA.
use std::hint::black_box;
use std::time::Instant;

// (i + j)(i + j + 1) is even, so the integer division is exact.
fn entry(i: usize, j: usize) -> f64 {
    1.0 / ((i + j) * (i + j + 1) / 2 + i + 1) as f64
}

// The product with a matrix given by its entries; each row's sum runs over j
// in order, as the spec fixes.
fn multiply(u: &[f64], matrix: impl Fn(usize, usize) -> f64) -> Vec<f64> {
    (0..u.len())
        .map(|i| u.iter().enumerate().fold(0.0, |sum, (j, x)| sum + matrix(i, j) * x))
        .collect()
}

fn times_at_a(u: &[f64]) -> Vec<f64> {
    let product = multiply(u, entry);
    multiply(&product, |i, j| entry(j, i))
}

fn dot(a: &[f64], b: &[f64]) -> f64 {
    a.iter().zip(b).fold(0.0, |sum, (x, y)| sum + x * y)
}

fn kernel(n: usize) -> f64 {
    let mut u = vec![1.0; n];
    let mut v = u.clone();
    for _ in 0..10 {
        v = times_at_a(&u);
        u = times_at_a(&v);
    }
    (dot(&u, &v) / dot(&v, &v)).sqrt()
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(1000);
    black_box(kernel(black_box(n)));
    let started = Instant::now();
    let norm = black_box(kernel(black_box(n)));
    let elapsed = started.elapsed().as_nanos();
    println!("{:.9}", norm);
    println!("bench kernel_ns={}", elapsed);
}
