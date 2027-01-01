// Rust's standard concurrency: a thread per worker, a channel as its inbox.
use std::hint::black_box;
use std::sync::mpsc::{channel, Receiver, Sender};
use std::thread;
use std::time::Instant;

const RING: usize = 503;

// Passes tokens on until it receives 0, or until the worker before it stops.
fn worker(id: usize, inbox: Receiver<u64>, next: Sender<u64>, done: Sender<usize>) {
    for token in inbox {
        if token == 0 {
            done.send(id).expect("nobody waits for the ring");
            return;
        }
        if next.send(token - 1).is_err() {
            return;
        }
    }
}

fn kernel(hops: u64) -> usize {
    let (senders, inboxes): (Vec<_>, Vec<_>) = (0..RING).map(|_| channel()).unzip();
    let (done, finished) = channel();
    thread::scope(|scope| {
        for (i, inbox) in inboxes.into_iter().enumerate() {
            let next = senders[(i + 1) % RING].clone();
            let done = done.clone();
            scope.spawn(move || worker(i + 1, inbox, next, done));
        }
        senders[0].send(hops).expect("the first worker stopped");
        // With these gone, a worker that stops ends the next one's inbox, and
        // so on around the ring; the scope waits for them all.
        drop(senders);
        finished.recv().expect("the ring stopped early")
    })
}

fn main() {
    let hops: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(500000);
    black_box(kernel(black_box(hops)));
    let started = Instant::now();
    let finisher = black_box(kernel(black_box(hops)));
    let elapsed = started.elapsed().as_nanos();
    println!("{finisher}");
    println!("bench kernel_ns={elapsed}");
}
