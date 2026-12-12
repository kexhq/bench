defmodule BinaryTrees do
  def build(0), do: :leaf
  def build(depth), do: {:node, build(depth - 1), build(depth - 1)}

  def check(:leaf), do: 1
  def check({:node, left, right}), do: 1 + check(left) + check(right)

  def kernel(n) do
    max_depth = max(6, n)
    stretch = max_depth + 1
    stretch_line = "stretch tree of depth #{stretch}\t check: #{check(build(stretch))}"
    long_lived = build(max_depth)

    rows =
      for depth <- 4..max_depth//2 do
        iterations = Bitwise.bsl(1, max_depth - depth + 4)
        sum = Enum.reduce(1..iterations, 0, fn _, acc -> acc + check(build(depth)) end)
        "#{iterations}\t trees of depth #{depth}\t check: #{sum}"
      end

    [stretch_line | rows] ++ ["long lived tree of depth #{max_depth}\t check: #{check(long_lived)}"]
  end

  def main(args) do
    n =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 16
      end

    kernel(n)
    started = System.monotonic_time(:nanosecond)
    lines = kernel(n)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(lines, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
