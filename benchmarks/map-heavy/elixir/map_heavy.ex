defmodule MapHeavy do
  # Insert, update, delete and look up on one large map, each step a new map.
  def kernel(count) do
    inserted = Enum.reduce(0..(count - 1)//1, %{}, fn i, m -> Map.put(m, rem(i * 7919, count), i) end)

    updated =
      Enum.reduce(0..(2 * count - 1)//1, inserted, fn i, m ->
        Map.update!(m, rem(i * 31, count), &(&1 + rem(i, 7)))
      end)

    pruned = Enum.reduce(0..div(count - 1, 3)//1, updated, fn i, m -> Map.delete(m, i * 3) end)

    total =
      Enum.reduce(0..(count - 1)//1, 0, fn i, sum -> sum + Map.get(pruned, rem(i * 13, count), 0) end)

    [map_size(pruned), total]
  end

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 200_000
      end

    kernel(count)
    started = System.monotonic_time(:nanosecond)
    results = kernel(count)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
