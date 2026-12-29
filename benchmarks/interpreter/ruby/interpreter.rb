# A class per kind of node, each evaluating itself.
Number = Struct.new(:value) do
  def evaluate(_env, _program) = value
end

Variable = Struct.new(:name) do
  def evaluate(env, _program) = env.fetch(name)
end

Add = Struct.new(:a, :b) do
  def evaluate(env, program) = a.evaluate(env, program) + b.evaluate(env, program)
end

Subtract = Struct.new(:a, :b) do
  def evaluate(env, program) = a.evaluate(env, program) - b.evaluate(env, program)
end

Remainder = Struct.new(:a, :b) do
  def evaluate(env, program) = a.evaluate(env, program) % b.evaluate(env, program)
end

Less = Struct.new(:a, :b) do
  def evaluate(env, program) = a.evaluate(env, program) < b.evaluate(env, program) ? 1 : 0
end

If = Struct.new(:condition, :yes, :no) do
  def evaluate(env, program)
    condition.evaluate(env, program).zero? ? no.evaluate(env, program) : yes.evaluate(env, program)
  end
end

Call = Struct.new(:name, :arguments) do
  def evaluate(env, program)
    values = arguments.map { |argument| argument.evaluate(env, program) }
    function = program.fetch(name)
    function.body.evaluate(function.parameters.zip(values).to_h, program)
  end
end

Function = Struct.new(:parameters, :body)

def program
  n = Variable.new("n")
  a = Variable.new("a")
  b = Variable.new("b")
  {
    "fib" => Function.new(
      ["n"],
      If.new(
        Less.new(n, Number.new(2)),
        n,
        Add.new(
          Call.new("fib", [Subtract.new(n, Number.new(1))]),
          Call.new("fib", [Subtract.new(n, Number.new(2))])
        )
      )
    ),
    "gcd" => Function.new(%w[a b], If.new(b, Call.new("gcd", [b, Remainder.new(a, b)]), a))
  }
end

def kernel(program, n)
  fib = Call.new("fib", [Number.new(n)]).evaluate({}, program)
  divisors = (1..1000 * n).sum do |i|
    Call.new("gcd", [Number.new(i), Number.new(360_360)]).evaluate({}, program)
  end
  [fib, divisors]
end

n = (ARGV.first || 26).to_i
functions = program
kernel(functions, n)
started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
results = kernel(functions, n)
elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - started
puts results
puts "bench kernel_ns=#{elapsed}"
