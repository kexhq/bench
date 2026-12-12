-module(spectral_norm).
-export([main/1]).

%% The spectral norm of the infinite matrix A, truncated to n×n, by the power
%% method: ten rounds of multiplying by AᵀA.

entry(I, J) -> 1.0 / ((I + J) * (I + J + 1) div 2 + I + 1).

%% The product with a matrix given by its entries; each row's sum runs over j
%% in order, as the spec fixes.
multiply(U, Matrix) ->
    [element(2, lists:foldl(fun(X, {J, Sum}) -> {J + 1, Sum + Matrix(I, J) * X} end, {0, 0.0}, U))
     || I <- lists:seq(0, length(U) - 1)].

times_ata(U) ->
    Product = multiply(U, fun entry/2),
    multiply(Product, fun(I, J) -> entry(J, I) end).

dot(A, B) -> lists:foldl(fun({X, Y}, Sum) -> Sum + X * Y end, 0.0, lists:zip(A, B)).

kernel(N) ->
    Ones = lists:duplicate(N, 1.0),
    {U, V} = lists:foldl(fun(_, {Current, _}) ->
                                 Half = times_ata(Current),
                                 {times_ata(Half), Half}
                         end, {Ones, Ones}, lists:seq(1, 10)),
    math:sqrt(dot(U, V) / dot(V, V)).

main(Args) ->
    N = case Args of
            [A | _] -> binary_to_integer(A);
            [] -> 1000
        end,
    kernel(N),
    Started = erlang:monotonic_time(nanosecond),
    Norm = kernel(N),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    io:format("~.9f~n", [Norm]),
    io:format("bench kernel_ns=~b~n", [Elapsed]).
