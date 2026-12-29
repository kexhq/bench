-module(server_calls).
-behaviour(gen_server).
-export([main/1]).
-export([init/1, handle_call/3, handle_cast/2]).

-define(CLIENTS, 50).

add(Server, Amount) -> gen_server:call(Server, {add, Amount}).
total(Server) -> gen_server:call(Server, total).

init([]) -> {ok, {0, 0}}.

handle_call({add, Amount}, _From, {Count, Total}) ->
    {reply, Count + 1, {Count + 1, Total + Amount}};
handle_call(total, _From, {_, Total} = State) ->
    {reply, Total, State}.

handle_cast(_Message, State) -> {noreply, State}.

%% One client: every call waits for its answer before the next is made.
client(_Server, _Amount, 0, Sum) -> Sum;
client(Server, Amount, Calls, Sum) ->
    client(Server, Amount, Calls - 1, Sum + add(Server, Amount)).

kernel(Calls) ->
    {ok, Server} = gen_server:start_link(?MODULE, [], []),
    Parent = self(),
    Clients = [spawn_link(fun() -> Parent ! {self(), client(Server, Id, Calls, 0)} end)
               || Id <- lists:seq(1, ?CLIENTS)],
    Answered = lists:sum([receive {Client, Sum} -> Sum end || Client <- Clients]),
    Total = total(Server),
    ok = gen_server:stop(Server),
    [Answered, Total].

main(Args) ->
    Calls = case Args of
        [A | _] -> binary_to_integer(A);
        [] -> 4000
    end,
    kernel(Calls),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Calls),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
