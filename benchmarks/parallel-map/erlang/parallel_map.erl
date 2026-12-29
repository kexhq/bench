-module(parallel_map).
-export([main/1]).

-define(PARTS, 64).

indivisible(N, D) when D * D > N -> true;
indivisible(N, D) when N rem D =:= 0 -> false;
indivisible(N, D) -> indivisible(N, D + 2).

prime(N) when N < 3 -> N =:= 2;
prime(N) when N rem 2 =:= 0 -> false;
prime(N) -> indivisible(N, 3).

%% How many primes there are from N up to End, and their sum.
primes(End, End, Count, Sum) -> {Count, Sum};
primes(N, End, Count, Sum) ->
    case prime(N) of
        true -> primes(N + 1, End, Count + 1, Sum + N);
        false -> primes(N + 1, End, Count, Sum)
    end.

kernel(Limit) ->
    Width = Limit div ?PARTS,
    Parent = self(),
    Parts = [spawn_link(fun() -> Parent ! {self(), primes(P * Width, (P + 1) * Width, 0, 0)} end)
             || P <- lists:seq(0, ?PARTS - 1)],
    {Counts, Sums} = lists:unzip([receive {Part, Found} -> Found end || Part <- Parts]),
    [lists:sum(Counts), lists:sum(Sums)].

main(Args) ->
    Limit = case Args of
        [A | _] -> binary_to_integer(A);
        [] -> 2000000
    end,
    kernel(Limit),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Limit),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
