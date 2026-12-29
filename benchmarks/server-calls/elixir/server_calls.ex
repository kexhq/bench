defmodule ServerCalls.Tally do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, [])
  def add(server, amount), do: GenServer.call(server, {:add, amount})
  def total(server), do: GenServer.call(server, :total)

  @impl true
  def init([]), do: {:ok, %{count: 0, total: 0}}

  @impl true
  def handle_call({:add, amount}, _from, %{count: count, total: total}) do
    {:reply, count + 1, %{count: count + 1, total: total + amount}}
  end

  def handle_call(:total, _from, state), do: {:reply, state.total, state}
end

defmodule ServerCalls do
  alias ServerCalls.Tally

  @clients 50

  # One client: every call waits for its answer before the next is made.
  defp client(server, amount, calls) do
    Enum.reduce(1..calls//1, 0, fn _, sum -> sum + Tally.add(server, amount) end)
  end

  def kernel(calls) do
    {:ok, server} = Tally.start_link()

    answered =
      1..@clients
      |> Enum.map(fn id -> Task.async(fn -> client(server, id, calls) end) end)
      |> Task.await_many(:infinity)
      |> Enum.sum()

    total = Tally.total(server)
    GenServer.stop(server)
    [answered, total]
  end

  def main(args) do
    calls =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 4000
      end

    kernel(calls)
    started = System.monotonic_time(:nanosecond)
    results = kernel(calls)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
