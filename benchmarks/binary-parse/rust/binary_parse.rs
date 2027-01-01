// Packets borrow their payload from the message they are read from.
use std::hint::black_box;
use std::time::Instant;

struct Packet<'a> {
    kind: u8,
    id: u32,
    payload: &'a [u8],
}

fn adler32(data: &[u8]) -> u32 {
    let (a, b) = data.iter().fold((1, 0), |(a, b), &byte| {
        let a = (a + u32::from(byte)) % 65521;
        (a, (b + a) % 65521)
    });
    b * 65536 + a
}

fn message(count: u32) -> Vec<u8> {
    let mut data = Vec::new();
    for i in 0..count {
        let payload: Vec<u8> = (0..(i * 7) % 64).map(|j| ((i + 31 * j) % 256) as u8).collect();
        data.push((i % 3) as u8);
        data.extend((i * 7919).to_be_bytes());
        data.extend((payload.len() as u16).to_be_bytes());
        data.extend(&payload);
        data.extend(adler32(&payload).to_be_bytes());
    }
    data
}

// The packet at the start of `data`, whether its checksum is right, and what
// follows it; None when `data` ends before the packet does.
fn packet(data: &[u8]) -> Option<(Packet<'_>, bool, &[u8])> {
    let (kind, rest) = data.split_first()?;
    let (id, rest) = rest.split_first_chunk()?;
    let (length, rest) = rest.split_first_chunk()?;
    let (payload, rest) = rest.split_at_checked(usize::from(u16::from_be_bytes(*length)))?;
    let (checksum, rest) = rest.split_first_chunk()?;
    let valid = adler32(payload) == u32::from_be_bytes(*checksum);
    Some((Packet { kind: *kind, id: u32::from_be_bytes(*id), payload }, valid, rest))
}

fn parse(mut data: &[u8]) -> Vec<Packet<'_>> {
    let mut packets = Vec::new();
    while let Some((found, valid, rest)) = packet(data) {
        if valid {
            packets.push(found);
        }
        data = rest;
    }
    packets
}

fn kernel(data: &[u8]) -> [u64; 3] {
    let packets = parse(data);
    [
        packets.len() as u64,
        packets.iter().map(|p| u64::from(p.id)).sum(),
        packets.iter().map(|p| u64::from(p.kind) * p.payload.len() as u64).sum(),
    ]
}

fn main() {
    let count: u32 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(100000);
    let data = message(count);
    black_box(kernel(black_box(&data)));
    let started = Instant::now();
    let results = black_box(kernel(black_box(&data)));
    let elapsed = started.elapsed().as_nanos();
    for n in results {
        println!("{n}");
    }
    println!("bench kernel_ns={elapsed}");
}
