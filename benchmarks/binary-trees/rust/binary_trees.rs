// Allocates and walks many short-lived trees, each node in a Box of its own.
use std::hint::black_box;
use std::time::Instant;

struct Node {
    children: Option<(Box<Node>, Box<Node>)>,
}

fn build(depth: u32) -> Box<Node> {
    Box::new(Node {
        children: (depth > 0).then(|| (build(depth - 1), build(depth - 1))),
    })
}

fn check(node: &Node) -> u64 {
    match &node.children {
        Some((left, right)) => 1 + check(left) + check(right),
        None => 1,
    }
}

fn kernel(n: u32) -> Vec<String> {
    let max_depth = n.max(6);
    let stretch = max_depth + 1;
    let mut lines = vec![format!(
        "stretch tree of depth {stretch}\t check: {}",
        check(&build(stretch))
    )];
    let long_lived = build(max_depth);

    for depth in (4..=max_depth).step_by(2) {
        let iterations = 1u64 << (max_depth - depth + 4);
        let sum: u64 = (0..iterations).map(|_| check(&build(black_box(depth)))).sum();
        lines.push(format!("{iterations}\t trees of depth {depth}\t check: {sum}"));
    }

    lines.push(format!(
        "long lived tree of depth {max_depth}\t check: {}",
        check(&long_lived)
    ));
    lines
}

fn main() {
    let n: u32 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(16);
    black_box(kernel(black_box(n)));
    let started = Instant::now();
    let lines = black_box(kernel(black_box(n)));
    let elapsed = started.elapsed().as_nanos();
    println!("{}", lines.join("\n"));
    println!("bench kernel_ns={elapsed}");
}
