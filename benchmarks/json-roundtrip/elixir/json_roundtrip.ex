defmodule JsonRoundtrip do
  def document(count) do
    for i <- 0..(count - 1)//1 do
      %{
        "id" => i,
        "name" => "item-#{i}",
        "tags" => ["t#{rem(i, 7)}", "u#{rem(i, 11)}"],
        "active" => rem(i, 3) == 0,
        "price" => rem(i * 37, 10000)
      }
    end
  end

  defp weigh(%{"id" => id, "price" => price, "active" => active, "tags" => tags, "name" => name}) do
    id + price + if(active, do: 1, else: 0) + length(tags) + String.length(name)
  end

  def kernel(items) do
    text = JSON.encode!(items)
    rows = JSON.decode!(text)
    [length(rows), Enum.reduce(rows, 0, fn row, sum -> sum + weigh(row) end)]
  end

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 50_000
      end

    items = document(count)
    kernel(items)
    started = System.monotonic_time(:nanosecond)
    results = kernel(items)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
