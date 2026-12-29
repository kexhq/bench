defmodule Interpreter do
  defp evaluate({:number, value}, _env, _program), do: value
  defp evaluate({:variable, name}, env, _program), do: Map.fetch!(env, name)
  defp evaluate({:add, a, b}, env, program), do: evaluate(a, env, program) + evaluate(b, env, program)
  defp evaluate({:subtract, a, b}, env, program), do: evaluate(a, env, program) - evaluate(b, env, program)
  defp evaluate({:remainder, a, b}, env, program), do: rem(evaluate(a, env, program), evaluate(b, env, program))

  defp evaluate({:less, a, b}, env, program) do
    if evaluate(a, env, program) < evaluate(b, env, program), do: 1, else: 0
  end

  defp evaluate({:if, condition, yes, no}, env, program) do
    case evaluate(condition, env, program) do
      0 -> evaluate(no, env, program)
      _ -> evaluate(yes, env, program)
    end
  end

  defp evaluate({:call, name, arguments}, env, program) do
    values = Enum.map(arguments, &evaluate(&1, env, program))
    {parameters, body} = Map.fetch!(program, name)
    evaluate(body, Map.new(Enum.zip(parameters, values)), program)
  end

  def program do
    n = {:variable, "n"}
    a = {:variable, "a"}
    b = {:variable, "b"}

    %{
      "fib" =>
        {["n"],
         {:if, {:less, n, {:number, 2}}, n,
          {:add, {:call, "fib", [{:subtract, n, {:number, 1}}]},
           {:call, "fib", [{:subtract, n, {:number, 2}}]}}}},
      "gcd" => {["a", "b"], {:if, b, {:call, "gcd", [b, {:remainder, a, b}]}, a}}
    }
  end

  def kernel(program, n) do
    fib = evaluate({:call, "fib", [{:number, n}]}, %{}, program)

    divisors =
      Enum.reduce(1..(1000 * n)//1, 0, fn i, sum ->
        sum + evaluate({:call, "gcd", [{:number, i}, {:number, 360_360}]}, %{}, program)
      end)

    [fib, divisors]
  end

  def main(args) do
    n =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 26
      end

    functions = program()
    kernel(functions, n)
    started = System.monotonic_time(:nanosecond)
    results = kernel(functions, n)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(results, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
