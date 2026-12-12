# The Benchmarks Game's regex-redux variants: each matches an 8-letter
# sequence or its reverse complement.
VARIANTS = %w[
  agggtaaa|tttaccct
  [cgt]gggtaaa|tttaccc[acg]
  a[act]ggtaaa|tttacc[agt]t
  ag[act]gtaaa|tttac[agt]ct
  agg[act]taaa|ttta[agt]cct
  aggg[acg]aaa|ttt[cgt]ccct
  agggt[cgt]aa|tt[acg]accct
  agggta[cgt]a|t[acg]taccct
  agggtaa[cgt]|[acg]ttaccct
].freeze

# `count` letters of a, c, g and t from the Benchmarks Game's generator.
def sequence(count)
  seed = 42
  letters = Array.new(count) do
    seed = (seed * 3877 + 29_573) % 139_968
    "acgt"[seed * 4 / 139_968]
  end
  letters.join
end

def kernel(text)
  counts = VARIANTS.map { |source| "#{source} #{text.scan(Regexp.new(source)).size}" }
  replaced = text.gsub(/a[cg]t|t[cg]a/, "<>")
  counts + [replaced.length.to_s]
end

count = (ARGV.first || 500_000).to_i
text = sequence(count)
kernel(text)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(text)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
