# Ruby's standard concurrency: a thread per worker, a Thread::Queue as each
# worker's inbox.
RING = 503

def kernel(hops)
  inboxes = Array.new(RING) { Thread::Queue.new }
  done = Thread::Queue.new
  workers = (0...RING).map do |i|
    Thread.new(inboxes[i], inboxes[(i + 1) % RING], i + 1) do |inbox, following, id|
      loop do
        token = inbox.pop
        if token.zero?
          done << id
          break
        end
        following << token - 1
      end
    end
  end
  inboxes[0] << hops
  finisher = done.pop
  workers.each(&:kill).each(&:join)
  finisher
end

hops = (ARGV.first || 500_000).to_i
kernel(hops)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
finisher = kernel(hops)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts finisher
puts "bench kernel_ns=#{elapsed}"
