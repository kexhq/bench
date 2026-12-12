defmodule ProcessRing do
  @ring 503

  defp pass(id, next, done) do
    receive do
      {:token, 0} ->
        send(done, {:finished, id})

      {:token, n} ->
        send(next, {:token, n - 1})
        pass(id, next, done)
    end
  end

  defp worker(id, done) do
    spawn(fn ->
      receive do
        {:wire, next} -> pass(id, next, done)
      end
    end)
  end

  def kernel(hops) do
    done = self()
    workers = for id <- 1..@ring, do: worker(id, done)
    [first | rest] = workers
    Enum.each(Enum.zip(workers, rest ++ [first]), fn {w, next} -> send(w, {:wire, next}) end)
    send(first, {:token, hops})

    finisher =
      receive do
        {:finished, id} -> id
      end

    Enum.each(workers, &Process.exit(&1, :kill))
    finisher
  end

  def main(args) do
    hops =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 500_000
      end

    kernel(hops)
    started = System.monotonic_time(:nanosecond)
    finisher = kernel(hops)
    elapsed = System.monotonic_time(:nanosecond) - started
    IO.puts(finisher)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
