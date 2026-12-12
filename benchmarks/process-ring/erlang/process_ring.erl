-module(process_ring).
-export([main/1]).

-define(RING, 503).

pass(Id, Next, Done) ->
    receive
        {token, 0} -> Done ! {finished, Id};
        {token, N} -> Next ! {token, N - 1}, pass(Id, Next, Done)
    end.

worker(Id, Done) ->
    spawn(fun() -> receive {wire, Next} -> pass(Id, Next, Done) end end).

kernel(Hops) ->
    Done = self(),
    Workers = [worker(Id, Done) || Id <- lists:seq(1, ?RING)],
    [First | Rest] = Workers,
    lists:foreach(fun({W, Next}) -> W ! {wire, Next} end, lists:zip(Workers, Rest ++ [First])),
    First ! {token, Hops},
    Finisher = receive {finished, Id} -> Id end,
    lists:foreach(fun(W) -> exit(W, kill) end, Workers),
    Finisher.

main(Args) ->
    Hops = case Args of
               [A | _] -> binary_to_integer(A);
               [] -> 500000
           end,
    kernel(Hops),
    Started = erlang:monotonic_time(nanosecond),
    Finisher = kernel(Hops),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    io:format("~b~n", [Finisher]),
    io:format("bench kernel_ns=~b~n", [Elapsed]).
