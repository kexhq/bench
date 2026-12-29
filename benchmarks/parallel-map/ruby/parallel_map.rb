# Ruby's way to use several cores in one process: a Ractor per part. Threads
# would take turns, as only one runs Ruby code at a time.
Warning[:experimental] = false

PARTS = 64

def prime?(n)
  return n == 2 if n < 3
  return false if n.even?

  divisor = 3
  while divisor * divisor <= n
    return false if (n % divisor).zero?

    divisor += 2
  end
  true
end

# How many primes there are from `from` up to `to`, and their sum.
def primes(from, to)
  count = 0
  sum = 0
  (from...to).each do |n|
    next unless prime?(n)

    count += 1
    sum += n
  end
  [count, sum]
end

def kernel(limit)
  width = limit / PARTS
  parts = (0...PARTS).map do |part|
    Ractor.new(part * width, (part + 1) * width) { |from, to| primes(from, to) }
  end
  parts.map(&:value).transpose.map(&:sum)
end

limit = (ARGV.first || 2_000_000).to_i
kernel(limit)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(limit)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
