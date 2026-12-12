# The spectral norm of the infinite matrix A, truncated to n×n, by the power
# method: ten rounds of multiplying by AᵀA.
def entry(i, j)
  1.0 / ((i + j) * (i + j + 1) / 2 + i + 1)
end

# The product with a matrix given by its entries; each row's sum runs over j
# in order, as the spec fixes.
def multiply(u)
  (0...u.length).map do |i|
    sum = 0.0
    u.each_with_index { |x, j| sum += yield(i, j) * x }
    sum
  end
end

def times_ata(u)
  product = multiply(u) { |i, j| entry(i, j) }
  multiply(product) { |i, j| entry(j, i) }
end

def dot(a, b)
  a.zip(b).sum(0.0) { |x, y| x * y }
end

def kernel(n)
  u = Array.new(n, 1.0)
  v = u
  10.times do
    v = times_ata(u)
    u = times_ata(v)
  end
  Math.sqrt(dot(u, v) / dot(v, v))
end

n = (ARGV.first || 1000).to_i
kernel(n)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
norm = kernel(n)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts format("%.9f", norm)
puts "bench kernel_ns=#{elapsed}"
