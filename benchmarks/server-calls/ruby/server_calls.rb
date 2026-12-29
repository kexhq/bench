# Ruby's standard concurrency: a thread for the server and for each client.
# A request carries the queue its client waits on.
CLIENTS = 50

class Tally
  def initialize
    @requests = Thread::Queue.new
    @count = 0
    @total = 0
    @thread = Thread.new { serve }
  end

  def add(amount, replies)
    @requests << [:add, amount, replies]
    replies.pop
  end

  def total(replies)
    @requests << [:total, nil, replies]
    replies.pop
  end

  def stop
    @requests.close
    @thread.join
  end

  private

  def serve
    while (request = @requests.pop)
      kind, amount, replies = request
      case kind
      when :add
        @count += 1
        @total += amount
        replies << @count
      when :total
        replies << @total
      end
    end
  end
end

def client(tally, amount, calls)
  replies = Thread::Queue.new
  sum = 0
  calls.times { sum += tally.add(amount, replies) }
  sum
end

def kernel(calls)
  tally = Tally.new
  clients = (1..CLIENTS).map { |id| Thread.new { client(tally, id, calls) } }
  answered = clients.sum(&:value)
  total = tally.total(Thread::Queue.new)
  tally.stop
  [answered, total]
end

calls = (ARGV.first || 4000).to_i
kernel(calls)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(calls)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
