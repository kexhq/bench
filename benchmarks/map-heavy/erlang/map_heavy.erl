-module(map_heavy).
-export([main/1]).

%% Insert, update, delete and look up on one large map, each step a new map.
kernel(Count) ->
    Inserted = lists:foldl(fun(I, M) -> M#{(I * 7919) rem Count => I} end,
                           #{}, lists:seq(0, Count - 1)),
    Updated = lists:foldl(fun(I, M) ->
                                  K = (I * 31) rem Count,
                                  M#{K := maps:get(K, M) + I rem 7}
                          end, Inserted, lists:seq(0, 2 * Count - 1)),
    Pruned = lists:foldl(fun(I, M) -> maps:remove(I * 3, M) end,
                         Updated, lists:seq(0, (Count - 1) div 3)),
    Total = lists:foldl(fun(I, Sum) -> Sum + maps:get((I * 13) rem Count, Pruned, 0) end,
                        0, lists:seq(0, Count - 1)),
    [map_size(Pruned), Total].

main(Args) ->
    Count = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 200000
            end,
    kernel(Count),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Count),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
