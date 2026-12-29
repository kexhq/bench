defmodule BinaryParse.Packet do
  defstruct [:kind, :id, :payload]
end

defmodule BinaryParse do
  alias BinaryParse.Packet

  defp adler32(data, a \\ 1, b \\ 0)

  defp adler32(<<byte, rest::binary>>, a, b) do
    next = rem(a + byte, 65521)
    adler32(rest, next, rem(b + next, 65521))
  end

  defp adler32(<<>>, a, b), do: b * 65536 + a

  defp packet(i) do
    length = rem(i * 7, 64)
    payload = for j <- 0..(length - 1)//1, into: <<>>, do: <<rem(i + 31 * j, 256)>>
    <<rem(i, 3), i * 7919::32, length::16, payload::binary, adler32(payload)::32>>
  end

  def message(count), do: for(i <- 0..(count - 1)//1, into: <<>>, do: packet(i))

  defp parse(
         <<kind, id::32, length::16, payload::binary-size(length), checksum::32, rest::binary>>,
         found
       ) do
    if adler32(payload) == checksum do
      parse(rest, [%Packet{kind: kind, id: id, payload: payload} | found])
    else
      parse(rest, found)
    end
  end

  defp parse(<<>>, found), do: found

  def kernel(data) do
    packets = parse(data, [])

    [
      length(packets),
      packets |> Enum.map(& &1.id) |> Enum.sum(),
      packets |> Enum.map(&(&1.kind * byte_size(&1.payload))) |> Enum.sum()
    ]
  end

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 100_000
      end

    data = message(count)
    kernel(data)
    started = System.monotonic_time(:nanosecond)
    results = kernel(data)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
