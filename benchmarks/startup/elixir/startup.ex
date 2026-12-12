defmodule Startup do
  # Starts, greets, and stops: what starting the runtime costs.
  def main(args) do
    IO.puts("hello #{List.first(args, "world")}")
    IO.puts("bench kernel_ns=0")
  end
end
