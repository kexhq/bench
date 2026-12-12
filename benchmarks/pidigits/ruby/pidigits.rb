# The digits of pi from the unbounded spigot (Gibbons), on Ruby's built-in
# arbitrary-precision Integer.
def kernel(count)
  digits = []
  k = 0
  acc = 0
  den = 1
  num = 1
  while digits.length < count
    k += 1
    odd = k * 2 + 1
    acc = (acc + num * 2) * odd
    den *= odd
    num *= k
    next if num > acc

    digit = (num * 3 + acc) / den
    next if digit != (num * 4 + acc) / den

    digits << digit
    acc = (acc - den * digit) * 10
    num *= 10
  end
  digits
end

count = (ARGV.first || 5000).to_i
kernel(count)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
digits = kernel(count)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts digits.last(10).join
puts digits.sum
puts "bench kernel_ns=#{elapsed}"
