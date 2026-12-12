-module(json_roundtrip).
-export([main/1]).

document(Count) ->
    [#{<<"id">> => I,
       <<"name">> => <<"item-", (integer_to_binary(I))/binary>>,
       <<"tags">> => [<<"t", (integer_to_binary(I rem 7))/binary>>,
                      <<"u", (integer_to_binary(I rem 11))/binary>>],
       <<"active">> => I rem 3 =:= 0,
       <<"price">> => (I * 37) rem 10000}
     || I <- lists:seq(0, Count - 1)].

weigh(#{<<"id">> := Id, <<"price">> := Price, <<"active">> := Active,
        <<"tags">> := Tags, <<"name">> := Name}) ->
    Id + Price + (case Active of true -> 1; false -> 0 end) + length(Tags) + string:length(Name).

kernel(Items) ->
    Text = iolist_to_binary(json:encode(Items)),
    Rows = json:decode(Text),
    [length(Rows), lists:foldl(fun(Row, Sum) -> Sum + weigh(Row) end, 0, Rows)].

main(Args) ->
    Count = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 50000
            end,
    Items = document(Count),
    kernel(Items),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Items),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
