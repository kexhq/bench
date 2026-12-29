-module(interpreter).
-export([main/1]).

evaluate({number, Value}, _Env, _Program) -> Value;
evaluate({variable, Name}, Env, _Program) -> maps:get(Name, Env);
evaluate({add, A, B}, Env, Program) -> evaluate(A, Env, Program) + evaluate(B, Env, Program);
evaluate({subtract, A, B}, Env, Program) -> evaluate(A, Env, Program) - evaluate(B, Env, Program);
evaluate({remainder, A, B}, Env, Program) -> evaluate(A, Env, Program) rem evaluate(B, Env, Program);
evaluate({less, A, B}, Env, Program) ->
    case evaluate(A, Env, Program) < evaluate(B, Env, Program) of
        true -> 1;
        false -> 0
    end;
evaluate({'if', Condition, Then, Else}, Env, Program) ->
    case evaluate(Condition, Env, Program) of
        0 -> evaluate(Else, Env, Program);
        _ -> evaluate(Then, Env, Program)
    end;
evaluate({call, Name, Arguments}, Env, Program) ->
    Values = [evaluate(Argument, Env, Program) || Argument <- Arguments],
    #{Name := {Parameters, Body}} = Program,
    evaluate(Body, maps:from_list(lists:zip(Parameters, Values)), Program).

program() ->
    N = {variable, <<"n">>},
    A = {variable, <<"a">>},
    B = {variable, <<"b">>},
    #{<<"fib">> =>
          {[<<"n">>],
           {'if', {less, N, {number, 2}},
            N,
            {add, {call, <<"fib">>, [{subtract, N, {number, 1}}]},
                  {call, <<"fib">>, [{subtract, N, {number, 2}}]}}}},
      <<"gcd">> =>
          {[<<"a">>, <<"b">>],
           {'if', B, {call, <<"gcd">>, [B, {remainder, A, B}]}, A}}}.

kernel(Program, N) ->
    Fib = evaluate({call, <<"fib">>, [{number, N}]}, #{}, Program),
    Divisors = lists:foldl(
                 fun(I, Sum) ->
                         Sum + evaluate({call, <<"gcd">>, [{number, I}, {number, 360360}]}, #{}, Program)
                 end, 0, lists:seq(1, 1000 * N)),
    [Fib, Divisors].

main(Args) ->
    Input = case Args of
        [A | _] -> binary_to_integer(A);
        [] -> 26
    end,
    Program = program(),
    kernel(Program, Input),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Program, Input),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
