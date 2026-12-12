%% The control: a fixed CPU-bound program that never changes. Its timing
%% says how steady the machine was during a session; a session whose control
%% varies too much is marked unreliable (see docs/design.md, "Control").
%%
%% Never edit this file: its history is only comparable with itself.
-module(control).
-export([main/1]).

prime(N) when N < 2 -> false;
prime(N) -> prime(N, 2).

prime(N, D) when D * D > N -> true;
prime(N, D) when N rem D =:= 0 -> false;
prime(N, D) -> prime(N, D + 1).

kernel(Limit) ->
    length([N || N <- lists:seq(1, Limit), prime(N)]).

main(Args) ->
    Limit = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 1000000
            end,
    kernel(Limit),
    Started = erlang:monotonic_time(nanosecond),
    Count = kernel(Limit),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    io:format("~b~n", [Count]),
    io:format("bench kernel_ns=~b~n", [Elapsed]).
