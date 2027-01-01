// Rust's standard concurrency: a thread for the server and for each client.
// A request carries the channel its client waits on.
use std::hint::black_box;
use std::sync::mpsc::{channel, Receiver, Sender};
use std::thread;
use std::time::Instant;

const CLIENTS: u64 = 50;

enum Request {
    Add(u64, Sender<u64>),
    Total(Sender<u64>),
}

// Answers requests until every client has dropped its sender.
fn serve(requests: Receiver<Request>) {
    let mut count = 0;
    let mut total = 0;
    for request in requests {
        // A client that has gone needs no answer.
        let _ = match request {
            Request::Add(amount, reply) => {
                count += 1;
                total += amount;
                reply.send(count)
            }
            Request::Total(reply) => reply.send(total),
        };
    }
}

fn client(server: Sender<Request>, amount: u64, calls: u64) -> u64 {
    let (reply, answer) = channel();
    (0..calls)
        .map(|_| {
            server.send(Request::Add(amount, reply.clone())).expect("the server stopped");
            answer.recv().expect("the server stopped")
        })
        .sum()
}

fn kernel(calls: u64) -> [u64; 2] {
    let (server, requests) = channel();
    thread::scope(|scope| {
        scope.spawn(move || serve(requests));
        let clients: Vec<_> = (1..=CLIENTS)
            .map(|id| {
                let server = server.clone();
                scope.spawn(move || client(server, id, calls))
            })
            .collect();
        let answered = clients.into_iter().map(|c| c.join().expect("a client panicked")).sum();
        let (reply, answer) = channel();
        server.send(Request::Total(reply)).expect("the server stopped");
        let total = answer.recv().expect("the server stopped");
        drop(server);
        [answered, total]
    })
}

fn main() {
    let calls: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(4000);
    black_box(kernel(black_box(calls)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(calls)));
    let elapsed = started.elapsed().as_nanos();
    for n in results {
        println!("{n}");
    }
    println!("bench kernel_ns={elapsed}");
}
