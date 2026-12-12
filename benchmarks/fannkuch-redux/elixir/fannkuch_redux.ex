defmodule FannkuchRedux do
  # Flips the front of every permutation of 0..n-1 until 0 leads, counting
  # flips. Permutations come in the Benchmarks Game's order, so the checksum
  # (flips added for even-numbered permutations, subtracted for odd) matches.

  defp flips([0 | _], done), do: done

  defp flips([k | _] = perm, done) do
    {front, back} = Enum.split(perm, k + 1)
    flips(Enum.reverse(front, back), done + 1)
  end

  # Moves the first element to position r, shifting the ones before it left.
  defp rotate([first | rest], r) do
    {front, back} = Enum.split(rest, r)
    front ++ [first | back]
  end

  # Resets the counters below r: count[r - 1] = r, down to r = 1.
  defp refill(count, 1), do: {count, 1}
  defp refill(count, r), do: refill(List.replace_at(count, r - 1, r), r - 1)

  # The next permutation and its counters, or nil after the last.
  defp advance(_perm, _count, n, n), do: nil

  defp advance(perm, count, r, n) do
    rotated = rotate(perm, r)
    left = Enum.at(count, r) - 1
    counted = List.replace_at(count, r, left)
    if left > 0, do: {rotated, counted, r}, else: advance(rotated, counted, r + 1, n)
  end

  defp search(perm, count, r, n, index, checksum, most) do
    {filled, at} = refill(count, r)
    flipped = flips(perm, 0)
    sum = if rem(index, 2) == 0, do: checksum + flipped, else: checksum - flipped

    case advance(perm, filled, at, n) do
      {next, counted, from} -> search(next, counted, from, n, index + 1, sum, max(most, flipped))
      nil -> {sum, max(most, flipped)}
    end
  end

  def kernel(n), do: search(Enum.to_list(0..(n - 1)), List.duplicate(0, n), n, n, 0, 0, 0)

  def main(args) do
    n =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 10
      end

    kernel(n)
    started = System.monotonic_time(:nanosecond)
    {checksum, most} = kernel(n)
    elapsed = System.monotonic_time(:nanosecond) - started
    IO.puts(checksum)
    IO.puts("Pfannkuchen(#{n}) = #{most}")
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
