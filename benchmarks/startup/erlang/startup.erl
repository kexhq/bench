-module(startup).
-export([main/1]).

%% Starts, greets, and stops: what starting the runtime costs.
main(Args) ->
    Name = case Args of
               [A | _] -> A;
               [] -> <<"world">>
           end,
    io:format("hello ~s~n", [Name]),
    io:format("bench kernel_ns=0~n").
