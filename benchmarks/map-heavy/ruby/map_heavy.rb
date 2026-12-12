# Insert, update, delete and look up on one large Hash, changed in place.
def kernel(count)
  map = {}
  count.times { |i| map[(i * 7919) % count] = i }
  (2 * count).times { |i| map[(i * 31) % count] += i % 7 }
  (0..(count - 1) / 3).each { |i| map.delete(i * 3) }
  total = 0
  count.times { |i| total += map.fetch((i * 13) % count, 0) }
  [map.size, total]
end

count = (ARGV.first || 200_000).to_i
kernel(count)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(count)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
