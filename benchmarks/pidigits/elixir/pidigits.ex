defmodule Pidigits do
  # The digits of pi from the unbounded spigot (Gibbons). Found digits are
  # collected newest first.
  defp spigot(0, _k, _acc, _den, _num, found), do: Enum.reverse(found)

  defp spigot(left, k, acc, den, num, found) do
    term = k + 1
    odd = term * 2 + 1
    acc2 = (acc + num * 2) * odd
    den2 = den * odd
    num2 = num * term

    if num2 > acc2 do
      spigot(left, term, acc2, den2, num2, found)
    else
      digit = div(num2 * 3 + acc2, den2)

      if digit == div(num2 * 4 + acc2, den2) do
        spigot(left - 1, term, (acc2 - den2 * digit) * 10, den2, num2 * 10, [digit | found])
      else
        spigot(left, term, acc2, den2, num2, found)
      end
    end
  end

  def kernel(count), do: spigot(count, 0, 0, 1, 1, [])

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 5000
      end

    kernel(count)
    started = System.monotonic_time(:nanosecond)
    digits = kernel(count)
    elapsed = System.monotonic_time(:nanosecond) - started
    IO.puts(digits |> Enum.take(-10) |> Enum.join())
    IO.puts(Enum.sum(digits))
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
