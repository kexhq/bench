require "json"

def document(count)
  (0...count).map do |i|
    {
      "id" => i,
      "name" => "item-#{i}",
      "tags" => ["t#{i % 7}", "u#{i % 11}"],
      "active" => (i % 3).zero?,
      "price" => (i * 37) % 10_000
    }
  end
end

def kernel(items)
  text = JSON.generate(items)
  rows = JSON.parse(text)
  sum = rows.sum do |row|
    row["id"] + row["price"] + (row["active"] ? 1 : 0) + row["tags"].length + row["name"].length
  end
  [rows.length, sum]
end

count = (ARGV.first || 50_000).to_i
items = document(count)
kernel(items)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(items)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
