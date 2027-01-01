// Tokio, Rust's usual lightweight concurrency: a task for the server and for
// each client. A request carries the oneshot channel its client awaits.
use std::hint::black_box;
use std::time::Instant;
use tokio::sync::mpsc::{unbounded_channel, UnboundedReceiver, UnboundedSender};
use tokio::sync::oneshot;

const CLIENTS: u64 = 50;

enum Request {
    Add(u64, oneshot::Sender<u64>),
    Total(oneshot::Sender<u64>),
}

// Answers requests until every sender is gone.
async fn serve(mut requests: UnboundedReceiver<Request>) {
    let mut count = 0;
    let mut total = 0;
    while let Some(request) = requests.recv().await {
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

async fn call(
    server: &UnboundedSender<Request>,
    request: impl FnOnce(oneshot::Sender<u64>) -> Request,
) -> u64 {
    let (reply, answer) = oneshot::channel();
    server.send(request(reply)).expect("the server stopped");
    answer.await.expect("the server stopped")
}

async fn client(server: UnboundedSender<Request>, amount: u64, calls: u64) -> u64 {
    let mut answered = 0;
    for _ in 0..calls {
        answered += call(&server, |reply| Request::Add(amount, reply)).await;
    }
    answered
}

async fn kernel(calls: u64) -> [u64; 2] {
    let (server, requests) = unbounded_channel();
    let serving = tokio::spawn(serve(requests));
    let clients: Vec<_> = (1..=CLIENTS)
        .map(|id| tokio::spawn(client(server.clone(), id, calls)))
        .collect();
    let mut answered = 0;
    for client in clients {
        answered += client.await.expect("a client panicked");
    }
    let total = call(&server, Request::Total).await;
    drop(server);
    serving.await.expect("the server panicked");
    [answered, total]
}

#[tokio::main]
async fn main() {
    let calls: u64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(4000);
    black_box(kernel(black_box(calls)).await);
    let started = Instant::now();
    let results = black_box(kernel(black_box(calls)).await);
    let elapsed = started.elapsed().as_nanos();
    for n in results {
        println!("{n}");
    }
    println!("bench kernel_ns={elapsed}");
}
