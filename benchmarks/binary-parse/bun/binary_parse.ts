interface Packet {
  kind: number;
  id: number;
  payload: Uint8Array;
}

function adler32(data: Uint8Array): number {
  let a = 1;
  let b = 0;
  for (const byte of data) {
    a = (a + byte) % 65521;
    b = (b + a) % 65521;
  }
  return b * 65536 + a;
}

function message(count: number): Uint8Array {
  const lengths = Array.from({ length: count }, (_, i) => (i * 7) % 64);
  const data = new Uint8Array(lengths.reduce((size, length) => size + 11 + length, 0));
  const view = new DataView(data.buffer);
  let offset = 0;
  lengths.forEach((length, i) => {
    view.setUint8(offset, i % 3);
    view.setUint32(offset + 1, i * 7919);
    view.setUint16(offset + 5, length);
    const payload = data.subarray(offset + 7, offset + 7 + length);
    for (let j = 0; j < length; j++) payload[j] = (i + 31 * j) % 256;
    view.setUint32(offset + 7 + length, adler32(payload));
    offset += 11 + length;
  });
  return data;
}

function parse(data: Uint8Array): Packet[] {
  const view = new DataView(data.buffer);
  const packets: Packet[] = [];
  let offset = 0;
  while (offset < data.length) {
    const kind = view.getUint8(offset);
    const id = view.getUint32(offset + 1);
    const length = view.getUint16(offset + 5);
    const payload = data.subarray(offset + 7, offset + 7 + length);
    const checksum = view.getUint32(offset + 7 + length);
    if (adler32(payload) === checksum) packets.push({ kind, id, payload });
    offset += 11 + length;
  }
  return packets;
}

function kernel(data: Uint8Array): number[] {
  const packets = parse(data);
  return [
    packets.length,
    packets.reduce((sum, p) => sum + p.id, 0),
    packets.reduce((sum, p) => sum + p.kind * p.payload.length, 0),
  ];
}

const count = Number(process.argv[2] ?? 100000);
const data = message(count);
kernel(data);
const started = process.hrtime.bigint();
const results = kernel(data);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
