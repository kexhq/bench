-module(pidigits).
-export([main/1]).

%% The digits of pi from the unbounded spigot (Gibbons). Found digits are
%% collected newest first.
spigot(0, _K, _Acc, _Den, _Num, Found) ->
    lists:reverse(Found);
spigot(Left, K, Acc, Den, Num, Found) ->
    Term = K + 1,
    Odd = Term * 2 + 1,
    Acc2 = (Acc + Num * 2) * Odd,
    Den2 = Den * Odd,
    Num2 = Num * Term,
    if
        Num2 > Acc2 ->
            spigot(Left, Term, Acc2, Den2, Num2, Found);
        true ->
            Digit = (Num2 * 3 + Acc2) div Den2,
            case (Num2 * 4 + Acc2) div Den2 of
                Digit ->
                    spigot(Left - 1, Term, (Acc2 - Den2 * Digit) * 10, Den2, Num2 * 10, [Digit | Found]);
                _ ->
                    spigot(Left, Term, Acc2, Den2, Num2, Found)
            end
    end.

kernel(Count) -> spigot(Count, 0, 0, 1, 1, []).

main(Args) ->
    Count = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 5000
            end,
    kernel(Count),
    Started = erlang:monotonic_time(nanosecond),
    Digits = kernel(Count),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    io:format("~s~n", [[$0 + D || D <- lists:nthtail(length(Digits) - 10, Digits)]]),
    io:format("~b~n", [lists:sum(Digits)]),
    io:format("bench kernel_ns=~b~n", [Elapsed]).
