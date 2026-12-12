-module(regex_redux).
-export([main/1]).

%% The Benchmarks Game's regex-redux variants: each matches an 8-letter
%% sequence or its reverse complement.
variants() ->
    ["agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
     "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
     "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct"].

%% `Count` letters of a, c, g and t from the Benchmarks Game's generator.
sequence(Count) ->
    {_, Letters} = lists:foldl(fun(_, {Seed, Found}) ->
                                       Next = (Seed * 3877 + 29573) rem 139968,
                                       {Next, [lists:nth(Next * 4 div 139968 + 1, "acgt") | Found]}
                               end, {42, []}, lists:seq(1, Count)),
    list_to_binary(lists:reverse(Letters)).

occurrences(Text, Source) ->
    case re:run(Text, Source, [global]) of
        {match, Matches} -> length(Matches);
        nomatch -> 0
    end.

kernel(Text) ->
    Counts = [io_lib:format("~s ~b", [V, occurrences(Text, V)]) || V <- variants()],
    Replaced = re:replace(Text, "a[cg]t|t[cg]a", "<>", [global, {return, binary}]),
    Counts ++ [integer_to_list(byte_size(Replaced))].

main(Args) ->
    Count = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 500000
            end,
    Text = sequence(Count),
    kernel(Text),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Text),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~s~n", [Line]) || Line <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
