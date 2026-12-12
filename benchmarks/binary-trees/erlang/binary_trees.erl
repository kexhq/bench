-module(binary_trees).
-export([main/1]).

build(0) -> leaf;
build(Depth) -> {node, build(Depth - 1), build(Depth - 1)}.

check(leaf) -> 1;
check({node, Left, Right}) -> 1 + check(Left) + check(Right).

sum_of_checks(_Depth, 0, Sum) -> Sum;
sum_of_checks(Depth, Iterations, Sum) ->
    sum_of_checks(Depth, Iterations - 1, Sum + check(build(Depth))).

kernel(N) ->
    MaxDepth = max(6, N),
    Stretch = MaxDepth + 1,
    StretchLine = io_lib:format("stretch tree of depth ~b\t check: ~b",
                                [Stretch, check(build(Stretch))]),
    LongLived = build(MaxDepth),
    Rows = [begin
                Iterations = 1 bsl (MaxDepth - Depth + 4),
                io_lib:format("~b\t trees of depth ~b\t check: ~b",
                              [Iterations, Depth, sum_of_checks(Depth, Iterations, 0)])
            end || Depth <- lists:seq(4, MaxDepth, 2)],
    LongLine = io_lib:format("long lived tree of depth ~b\t check: ~b",
                             [MaxDepth, check(LongLived)]),
    [StretchLine | Rows] ++ [LongLine].

main(Args) ->
    N = case Args of
            [A | _] -> binary_to_integer(A);
            [] -> 16
        end,
    kernel(N),
    Started = erlang:monotonic_time(nanosecond),
    Lines = kernel(N),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~s~n", [Line]) || Line <- Lines],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
