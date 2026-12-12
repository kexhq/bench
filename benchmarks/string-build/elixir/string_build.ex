defmodule StringBuild do
  # Builds a text line by line, then takes it apart again.
  def kernel(count) do
    text = Enum.map_join(0..(count - 1)//1, "\n", fn i -> "item-#{i}:#{rem(i * i, 1000)}" end)
    fields = text |> String.split("\n") |> Enum.map(&String.split(&1, ":"))
    total = Enum.reduce(fields, 0, fn [_, n], sum -> sum + String.to_integer(n) end)
    named = Enum.count(fields, fn [name, _] -> String.contains?(name, "99") end)
    [String.length(text), total, named]
  end

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 300_000
      end

    kernel(count)
    started = System.monotonic_time(:nanosecond)
    results = kernel(count)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
