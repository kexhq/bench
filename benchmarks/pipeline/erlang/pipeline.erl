-module(pipeline).
-export([main/1]).

%% A list comprehension, as Erlang code is written: the generator and its
%% filters in one expression.
kernel(Numbers) ->
    lists:sum([X div 2 || I <- Numbers, I rem 3 =/= 0,
                          X <- [(I * I) rem 1000003], X rem 2 =:= 0]).

main(Args) ->
    Count = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 5000000
            end,
    Numbers = lists:seq(1, Count),
    kernel(Numbers),
    Started = erlang:monotonic_time(nanosecond),
    Total = kernel(Numbers),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    io:format("~b~n", [Total]),
    io:format("bench kernel_ns=~b~n", [Elapsed]).
