import struct
import sys
import time

HEADER = struct.Struct(">BIH")
CHECKSUM = struct.Struct(">I")


class Packet:
    __slots__ = ("kind", "id", "payload")

    def __init__(self, kind, ident, payload):
        self.kind = kind
        self.id = ident
        self.payload = payload


def adler32(data):
    a = 1
    b = 0
    for byte in data:
        a = (a + byte) % 65521
        b = (b + a) % 65521
    return b * 65536 + a


def packet(i):
    length = i * 7 % 64
    payload = bytes((i + 31 * j) % 256 for j in range(length))
    return HEADER.pack(i % 3, i * 7919, length) + payload + CHECKSUM.pack(adler32(payload))


def message(count):
    return b"".join(packet(i) for i in range(count))


def parse(data):
    packets = []
    offset = 0
    while offset < len(data):
        kind, ident, length = HEADER.unpack_from(data, offset)
        start = offset + HEADER.size
        payload = data[start : start + length]
        (checksum,) = CHECKSUM.unpack_from(data, start + length)
        if adler32(payload) == checksum:
            packets.append(Packet(kind, ident, payload))
        offset = start + length + CHECKSUM.size
    return packets


def kernel(data):
    packets = parse(data)
    return [
        len(packets),
        sum(p.id for p in packets),
        sum(p.kind * len(p.payload) for p in packets),
    ]


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 100000
    data = message(count)
    kernel(data)
    started = time.perf_counter_ns()
    results = kernel(data)
    elapsed = time.perf_counter_ns() - started
    print(*results, sep="\n")
    print(f"bench kernel_ns={elapsed}")


main()
