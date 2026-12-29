defmodule ParallelMap do
  @parts 64

  defp indivisible?(n, d) when d * d > n, do: true
  defp indivisible?(n, d) when rem(n, d) == 0, do: false
  defp indivisible?(n, d), do: indivisible?(n, d + 2)

  defp prime?(n) when n < 3, do: n == 2
  defp prime?(n) when rem(n, 2) == 0, do: false
  defp prime?(n), do: indivisible?(n, 3)

  # How many primes there are in `numbers`, and their sum.
  defp primes(numbers) do
    Enum.reduce(numbers, {0, 0}, fn n, {count, sum} ->
      if prime?(n), do: {count + 1, sum + n}, else: {count, sum}
    end)
  end

  def kernel(limit) do
    width = div(limit, @parts)

    found =
      0..(@parts - 1)
      |> Enum.map(fn p -> Task.async(fn -> primes((p * width)..((p + 1) * width - 1)//1) end) end)
      |> Task.await_many(:infinity)

    {counts, sums} = Enum.unzip(found)
    [Enum.sum(counts), Enum.sum(sums)]
  end

  def main(args) do
    limit =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 2_000_000
      end

    kernel(limit)
    started = System.monotonic_time(:nanosecond)
    results = kernel(limit)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
