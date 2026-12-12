-module(string_build).
-export([main/1]).

%% Builds a text line by line, then takes it apart again.
kernel(Count) ->
    Lines = [[<<"item-">>, integer_to_binary(I), $:, integer_to_binary(I * I rem 1000)]
             || I <- lists:seq(0, Count - 1)],
    Text = iolist_to_binary(lists:join($\n, Lines)),
    Fields = [binary:split(Line, <<":">>) || Line <- binary:split(Text, <<"\n">>, [global])],
    Total = lists:sum([binary_to_integer(N) || [_, N] <- Fields]),
    Named = length([Name || [Name, _] <- Fields, binary:match(Name, <<"99">>) =/= nomatch]),
    [byte_size(Text), Total, Named].

main(Args) ->
    Count = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 300000
            end,
    kernel(Count),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Count),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
