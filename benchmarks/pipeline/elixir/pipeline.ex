defmodule Pipeline do
  # A pipeline of Enum calls, as Elixir code is written.
  def kernel(numbers) do
    numbers
    |> Enum.filter(&(rem(&1, 3) != 0))
    |> Enum.map(&rem(&1 * &1, 1_000_003))
    |> Enum.filter(&(rem(&1, 2) == 0))
    |> Enum.map(&div(&1, 2))
    |> Enum.sum()
  end

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 5_000_000
      end

    numbers = Enum.to_list(1..count)
    kernel(numbers)
    started = System.monotonic_time(:nanosecond)
    total = kernel(numbers)
    elapsed = System.monotonic_time(:nanosecond) - started
    IO.puts(total)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
