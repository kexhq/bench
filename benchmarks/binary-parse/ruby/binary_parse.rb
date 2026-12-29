Packet = Struct.new(:kind, :id, :payload)

def adler32(data)
  a = 1
  b = 0
  data.each_byte do |byte|
    a = (a + byte) % 65_521
    b = (b + a) % 65_521
  end
  b * 65_536 + a
end

def packet(i)
  length = i * 7 % 64
  payload = Array.new(length) { |j| (i + 31 * j) % 256 }.pack("C*")
  [i % 3, i * 7919, length].pack("CNn") + payload + [adler32(payload)].pack("N")
end

def message(count)
  (0...count).each_with_object("".b) { |i, data| data << packet(i) }
end

def parse(data)
  packets = []
  offset = 0
  while offset < data.bytesize
    kind, id, length = data.unpack("CNn", offset:)
    payload = data.byteslice(offset + 7, length)
    checksum = data.unpack1("N", offset: offset + 7 + length)
    packets << Packet.new(kind, id, payload) if adler32(payload) == checksum
    offset += 11 + length
  end
  packets
end

def kernel(data)
  packets = parse(data)
  [packets.length, packets.sum(&:id), packets.sum { |p| p.kind * p.payload.bytesize }]
end

count = (ARGV.first || 100_000).to_i
data = message(count)
kernel(data)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(data)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
