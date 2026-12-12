defmodule RegexRedux do
  # The Benchmarks Game's regex-redux variants: each matches an 8-letter
  # sequence or its reverse complement.
  @variants [
    "agggtaaa|tttaccct",
    "[cgt]gggtaaa|tttaccc[acg]",
    "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct",
    "agg[act]taaa|ttta[agt]cct",
    "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct",
    "agggta[cgt]a|t[acg]taccct",
    "agggtaa[cgt]|[acg]ttaccct"
  ]

  # `count` letters of a, c, g and t from the Benchmarks Game's generator.
  def sequence(count) do
    {_, letters} =
      Enum.reduce(1..count, {42, []}, fn _, {seed, found} ->
        next = rem(seed * 3877 + 29573, 139_968)
        {next, [String.at("acgt", div(next * 4, 139_968)) | found]}
      end)

    letters |> Enum.reverse() |> Enum.join()
  end

  def kernel(text) do
    counts =
      Enum.map(@variants, fn source ->
        "#{source} #{length(Regex.scan(Regex.compile!(source), text))}"
      end)

    replaced = Regex.replace(Regex.compile!("a[cg]t|t[cg]a"), text, "<>")
    counts ++ [Integer.to_string(String.length(replaced))]
  end

  def main(args) do
    count =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 500_000
      end

    text = sequence(count)
    kernel(text)
    started = System.monotonic_time(:nanosecond)
    results = kernel(text)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
