// The digits of pi from the unbounded spigot (Gibbons), on num-bigint.
use num_bigint::BigInt;
use std::hint::black_box;
use std::time::Instant;

fn kernel(count: usize) -> Vec<u32> {
    let mut digits = Vec::with_capacity(count);
    let mut k = 0u32;
    let mut acc = BigInt::ZERO;
    let mut den = BigInt::from(1u32);
    let mut num = BigInt::from(1u32);
    while digits.len() < count {
        k += 1;
        let odd = 2 * k + 1;
        acc = (acc + &num * 2u32) * odd;
        den *= odd;
        num *= k;
        if num > acc {
            continue;
        }
        let digit = (&num * 3u32 + &acc) / &den;
        if digit != (&num * 4u32 + &acc) / &den {
            continue;
        }
        acc = (acc - &den * &digit) * 10u32;
        num *= 10u32;
        digits.push(u32::try_from(digit).expect("a digit is below 10"));
    }
    digits
}

fn main() {
    let count: usize = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(5000);
    black_box(kernel(black_box(count)));
    let started = Instant::now();
    let digits = black_box(kernel(black_box(count)));
    let elapsed = started.elapsed().as_nanos();
    let last: String = digits[count.saturating_sub(10)..].iter().map(u32::to_string).collect();
    println!("{last}");
    println!("{}", digits.iter().sum::<u32>());
    println!("bench kernel_ns={elapsed}");
}
