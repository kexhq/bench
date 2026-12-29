-module(binary_parse).
-export([main/1]).

-record(packet, {kind, id, payload}).

adler32(Data) -> adler32(Data, 1, 0).

adler32(<<Byte, Rest/binary>>, A, B) ->
    Next = (A + Byte) rem 65521,
    adler32(Rest, Next, (B + Next) rem 65521);
adler32(<<>>, A, B) ->
    B * 65536 + A.

packet(I) ->
    Length = I * 7 rem 64,
    Payload = << <<((I + 31 * J) rem 256)>> || J <- lists:seq(0, Length - 1) >>,
    <<(I rem 3), (I * 7919):32, Length:16, Payload/binary, (adler32(Payload)):32>>.

message(Count) -> << <<(packet(I))/binary>> || I <- lists:seq(0, Count - 1) >>.

parse(<<Kind, Id:32, Length:16, Payload:Length/binary, Checksum:32, Rest/binary>>, Found) ->
    case adler32(Payload) of
        Checksum -> parse(Rest, [#packet{kind = Kind, id = Id, payload = Payload} | Found]);
        _ -> parse(Rest, Found)
    end;
parse(<<>>, Found) ->
    Found.

kernel(Data) ->
    Packets = parse(Data, []),
    [length(Packets),
     lists:sum([P#packet.id || P <- Packets]),
     lists:sum([P#packet.kind * byte_size(P#packet.payload) || P <- Packets])].

main(Args) ->
    Count = case Args of
        [A | _] -> binary_to_integer(A);
        [] -> 100000
    end,
    Data = message(Count),
    kernel(Data),
    Started = erlang:monotonic_time(nanosecond),
    Results = kernel(Data),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [N]) || N <- Results],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
