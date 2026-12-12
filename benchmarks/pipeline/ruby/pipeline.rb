# A chain of Enumerable calls, as Ruby code is written.
def kernel(numbers)
  numbers
    .select { |i| i % 3 != 0 }
    .map { |i| (i * i) % 1_000_003 }
    .select(&:even?)
    .map { |x| x / 2 }
    .sum
end

count = (ARGV.first || 5_000_000).to_i
numbers = (1..count).to_a
kernel(numbers)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
total = kernel(numbers)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts total
puts "bench kernel_ns=#{elapsed}"
