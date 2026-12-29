import gleam/dict.{type Dict}
import gleam/int
import gleam/io
import gleam/list
import gleam/result

type Expression {
  Number(Int)
  Variable(String)
  Add(Expression, Expression)
  Subtract(Expression, Expression)
  Remainder(Expression, Expression)
  Less(Expression, Expression)
  If(condition: Expression, yes: Expression, no: Expression)
  Call(name: String, arguments: List(Expression))
}

type Function {
  Function(parameters: List(String), body: Expression)
}

type Program =
  Dict(String, Function)

type Environment =
  Dict(String, Int)

fn evaluate(
  expression: Expression,
  environment: Environment,
  program: Program,
) -> Int {
  case expression {
    Number(value) -> value
    Variable(name) -> result.unwrap(dict.get(environment, name), 0)
    Add(a, b) ->
      evaluate(a, environment, program) + evaluate(b, environment, program)
    Subtract(a, b) ->
      evaluate(a, environment, program) - evaluate(b, environment, program)
    Remainder(a, b) ->
      evaluate(a, environment, program) % evaluate(b, environment, program)
    Less(a, b) ->
      case
        evaluate(a, environment, program) < evaluate(b, environment, program)
      {
        True -> 1
        False -> 0
      }
    If(condition, yes, no) ->
      case evaluate(condition, environment, program) {
        0 -> evaluate(no, environment, program)
        _ -> evaluate(yes, environment, program)
      }
    Call(name, arguments) -> {
      let values = list.map(arguments, evaluate(_, environment, program))
      case dict.get(program, name) {
        Ok(function) ->
          evaluate(
            function.body,
            dict.from_list(list.zip(function.parameters, values)),
            program,
          )
        Error(Nil) -> 0
      }
    }
  }
}

fn program() -> Program {
  let n = Variable("n")
  let a = Variable("a")
  let b = Variable("b")
  dict.from_list([
    #(
      "fib",
      Function(
        ["n"],
        If(
          Less(n, Number(2)),
          n,
          Add(
            Call("fib", [Subtract(n, Number(1))]),
            Call("fib", [Subtract(n, Number(2))]),
          ),
        ),
      ),
    ),
    #("gcd", Function(["a", "b"], If(b, Call("gcd", [b, Remainder(a, b)]), a))),
  ])
}

fn kernel(program: Program, n: Int) -> List(Int) {
  let fib = evaluate(Call("fib", [Number(n)]), dict.new(), program)
  let divisors =
    int.range(from: 1, to: 1000 * n + 1, with: 0, run: fn(sum, i) {
      let call = Call("gcd", [Number(i), Number(360_360)])
      sum + evaluate(call, dict.new(), program)
    })
  [fib, divisors]
}

pub fn main(args: List(String)) -> Nil {
  let n = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(26)
    [] -> 26
  }
  let functions = program()
  let _warmup = kernel(functions, n)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(functions, n)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
