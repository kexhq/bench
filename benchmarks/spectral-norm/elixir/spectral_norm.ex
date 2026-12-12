defmodule SpectralNorm do
  # The spectral norm of the infinite matrix A, truncated to n×n, by the power
  # method: ten rounds of multiplying by AᵀA.

  defp entry(i, j), do: 1.0 / (div((i + j) * (i + j + 1), 2) + i + 1)

  # The product with a matrix given by its entries; each row's sum runs over j
  # in order, as the spec fixes.
  defp multiply(u, matrix) do
    for i <- 0..(length(u) - 1)//1 do
      {_, total} = Enum.reduce(u, {0, 0.0}, fn x, {j, sum} -> {j + 1, sum + matrix.(i, j) * x} end)
      total
    end
  end

  defp times_ata(u) do
    u |> multiply(&entry/2) |> multiply(fn i, j -> entry(j, i) end)
  end

  defp dot(a, b), do: Enum.zip(a, b) |> Enum.reduce(0.0, fn {x, y}, sum -> sum + x * y end)

  def kernel(n) do
    ones = List.duplicate(1.0, n)

    {u, v} =
      Enum.reduce(1..10, {ones, ones}, fn _, {current, _} ->
        half = times_ata(current)
        {times_ata(half), half}
      end)

    :math.sqrt(dot(u, v) / dot(v, v))
  end

  def main(args) do
    n =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 1000
      end

    kernel(n)
    started = System.monotonic_time(:nanosecond)
    norm = kernel(n)
    elapsed = System.monotonic_time(:nanosecond) - started
    IO.puts(:erlang.float_to_binary(norm, decimals: 9))
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
