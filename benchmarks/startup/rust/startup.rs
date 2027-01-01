// Starts, greets, and stops: what starting a native program costs.
fn main() {
    let name = std::env::args().nth(1).unwrap_or_else(|| "world".to_string());
    println!("hello {name}");
    println!("bench kernel_ns=0");
}
