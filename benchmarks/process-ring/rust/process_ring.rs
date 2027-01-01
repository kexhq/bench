// Tokio, Rust's usual lightweight concurrency: a task per worker, a channel
// as its inbox.
use std::hint::black_box;
use std::time::Instant;
use tokio::sync::mpsc::{unbounded_channel, UnboundedReceiver, UnboundedSender};
use tokio::task::JoinSet;

const RING: usize = 503;

// Passes tokens on until it receives 0.
async fn worker(
    id: usize,
    mut inbox: UnboundedReceiver<u64>,
    next: UnboundedSender<u64>,
    done: UnboundedSender<usize>,
) {
    while let Some(token) = inbox.recv().await {
        if token == 0 {
            done.send(id).expect("nobody waits for the ring");
        } else {
            next.send(token - 1).expect("the next worker stopped");
        }
    }
}

async fn kernel(hops: u64) -> usize {
    let (senders, inboxes): (Vec<_>, Vec<_>) = (0..RING).map(|_| unbounded_channel()).unzip();
    let (done, mut finished) = unbounded_channel();
    let mut workers = JoinSet::new();
    for (i, inbox) in inboxes.into_iter().enumerate() {
        workers.spawn(worker(i + 1, inbox, senders[(i + 1) % RING].clone(), done.clone()));
    }
    senders[0].send(hops).expect("the first worker stopped");
    let finisher = finished.recv().await.expect("the ring stopped early");
    workers.shutdown().await;
    finisher
}

#[tokio::main]
async fn main() {
    let hops: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(500000);
    black_box(kernel(black_box(hops)).await);
    let started = Instant::now();
    let finisher = black_box(kernel(black_box(hops)).await);
    let elapsed = started.elapsed().as_nanos();
    println!("{finisher}");
    println!("bench kernel_ns={elapsed}");
}
