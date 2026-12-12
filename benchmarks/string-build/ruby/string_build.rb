# Builds a text line by line, then takes it apart again.
def kernel(count)
  text = (0...count).map { |i| "item-#{i}:#{(i * i) % 1000}" }.join("\n")
  fields = text.split("\n").map { |line| line.split(":") }
  total = fields.sum { |_, n| n.to_i }
  named = fields.count { |name, _| name.include?("99") }
  [text.length, total, named]
end

count = (ARGV.first || 300_000).to_i
kernel(count)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(count)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
