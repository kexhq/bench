-module(fannkuch_redux).
-export([main/1]).

%% Flips the front of every permutation of 0..n-1 until 0 leads, counting
%% flips. Permutations come in the Benchmarks Game's order, so the checksum
%% (flips added for even-numbered permutations, subtracted for odd) matches.

flips([0 | _], Done) -> Done;
flips([K | _] = Perm, Done) ->
    {Front, Back} = lists:split(K + 1, Perm),
    flips(lists:reverse(Front, Back), Done + 1).

%% Moves the first element to position R, shifting the ones before it left.
rotate([First | Rest], R) ->
    {Front, Back} = lists:split(R, Rest),
    Front ++ [First | Back].

set_at(Items, Index, Value) ->
    {Front, [_ | Back]} = lists:split(Index, Items),
    Front ++ [Value | Back].

%% Resets the counters below R: count[R - 1] = R, down to R = 1.
refill(Count, 1) -> {Count, 1};
refill(Count, R) -> refill(set_at(Count, R - 1, R), R - 1).

%% The next permutation and its counters, or none after the last.
advance(_Perm, _Count, N, N) -> none;
advance(Perm, Count, R, N) ->
    Rotated = rotate(Perm, R),
    Left = lists:nth(R + 1, Count) - 1,
    Counted = set_at(Count, R, Left),
    case Left > 0 of
        true -> {Rotated, Counted, R};
        false -> advance(Rotated, Counted, R + 1, N)
    end.

search(Perm, Count, R, N, Index, Checksum, Most) ->
    {Filled, At} = refill(Count, R),
    Flipped = flips(Perm, 0),
    Sum = case Index rem 2 of
              0 -> Checksum + Flipped;
              1 -> Checksum - Flipped
          end,
    case advance(Perm, Filled, At, N) of
        {Next, Counted, From} -> search(Next, Counted, From, N, Index + 1, Sum, max(Most, Flipped));
        none -> {Sum, max(Most, Flipped)}
    end.

kernel(N) ->
    search(lists:seq(0, N - 1), lists:duplicate(N, 0), N, N, 0, 0, 0).

main(Args) ->
    N = case Args of
            [A | _] -> binary_to_integer(A);
            [] -> 10
        end,
    kernel(N),
    Started = erlang:monotonic_time(nanosecond),
    {Checksum, Most} = kernel(N),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    io:format("~b~nPfannkuchen(~b) = ~b~n", [Checksum, N, Most]),
    io:format("bench kernel_ns=~b~n", [Elapsed]).
