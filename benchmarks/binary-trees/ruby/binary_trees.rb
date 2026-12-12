Node = Struct.new(:left, :right)

def build(depth)
  return Node.new(nil, nil) if depth.zero?

  Node.new(build(depth - 1), build(depth - 1))
end

def check(node)
  return 1 if node.left.nil?

  1 + check(node.left) + check(node.right)
end

def kernel(n)
  max_depth = [6, n].max
  stretch = max_depth + 1
  lines = ["stretch tree of depth #{stretch}\t check: #{check(build(stretch))}"]
  long_lived = build(max_depth)

  4.step(max_depth, 2) do |depth|
    iterations = 2**(max_depth - depth + 4)
    sum = 0
    iterations.times { sum += check(build(depth)) }
    lines << "#{iterations}\t trees of depth #{depth}\t check: #{sum}"
  end

  lines << "long lived tree of depth #{max_depth}\t check: #{check(long_lived)}"
end

n = (ARGV.first || 16).to_i
kernel(n)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
lines = kernel(n)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts lines
puts "bench kernel_ns=#{elapsed}"
