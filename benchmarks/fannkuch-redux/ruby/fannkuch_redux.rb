# Flips the front of every permutation of 0..n-1 until 0 leads, counting
# flips. Permutations come in the Benchmarks Game's order, so the checksum
# (flips added for even-numbered permutations, subtracted for odd) matches.
def kernel(n)
  perm1 = (0...n).to_a
  count = Array.new(n, 0)
  r = n
  index = 0
  checksum = 0
  most = 0
  loop do
    while r != 1
      count[r - 1] = r
      r -= 1
    end
    perm = perm1.dup
    flipped = 0
    while (k = perm[0]) != 0
      perm[0..k] = perm[0..k].reverse
      flipped += 1
    end
    most = flipped if flipped > most
    checksum += index.even? ? flipped : -flipped
    loop do
      return [checksum, most] if r == n

      perm1.insert(r, perm1.shift)
      count[r] -= 1
      break if count[r].positive?

      r += 1
    end
    index += 1
  end
end

n = (ARGV.first || 10).to_i
kernel(n)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
checksum, most = kernel(n)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts checksum
puts "Pfannkuchen(#{n}) = #{most}"
puts "bench kernel_ns=#{elapsed}"
