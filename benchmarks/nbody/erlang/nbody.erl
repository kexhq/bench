-module(nbody).
-export([main/1]).

-define(PI, 3.141592653589793).
-define(SOLAR_MASS, (4 * ?PI * ?PI)).
-define(DAYS_PER_YEAR, 365.24).

-record(body, {x, y, z, vx, vy, vz, mass}).

body(X, Y, Z, VX, VY, VZ, Mass) ->
    #body{x = X, y = Y, z = Z,
          vx = VX * ?DAYS_PER_YEAR, vy = VY * ?DAYS_PER_YEAR, vz = VZ * ?DAYS_PER_YEAR,
          mass = Mass * ?SOLAR_MASS}.

system() ->
    [body(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0),
     body(4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01,
          1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05,
          9.54791938424326609e-04),
     body(8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01,
          -2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05,
          2.85885980666130812e-04),
     body(1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01,
          2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05,
          4.36624404335156298e-05),
     body(1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01,
          2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05,
          5.15138902046611451e-05)].

offset_momentum([Sun | Planets] = Bodies) ->
    {PX, PY, PZ} = lists:foldl(
                     fun(B, {PX, PY, PZ}) ->
                             {PX + B#body.vx * B#body.mass,
                              PY + B#body.vy * B#body.mass,
                              PZ + B#body.vz * B#body.mass}
                     end, {0.0, 0.0, 0.0}, Bodies),
    [Sun#body{vx = 0 - PX / ?SOLAR_MASS, vy = 0 - PY / ?SOLAR_MASS, vz = 0 - PZ / ?SOLAR_MASS}
     | Planets].

energy([]) -> 0.0;
energy([B | Rest]) ->
    Kinetic = 0.5 * B#body.mass * (B#body.vx * B#body.vx + B#body.vy * B#body.vy + B#body.vz * B#body.vz),
    WithPotential = lists:foldl(
                      fun(O, E) ->
                              DX = B#body.x - O#body.x,
                              DY = B#body.y - O#body.y,
                              DZ = B#body.z - O#body.z,
                              E - (B#body.mass * O#body.mass) / math:sqrt(DX * DX + DY * DY + DZ * DZ)
                      end, Kinetic, Rest),
    WithPotential + energy(Rest).

interact(A, B, Dt) ->
    DX = A#body.x - B#body.x,
    DY = A#body.y - B#body.y,
    DZ = A#body.z - B#body.z,
    D2 = DX * DX + DY * DY + DZ * DZ,
    Mag = Dt / (D2 * math:sqrt(D2)),
    {A#body{vx = A#body.vx - DX * B#body.mass * Mag,
            vy = A#body.vy - DY * B#body.mass * Mag,
            vz = A#body.vz - DZ * B#body.mass * Mag},
     B#body{vx = B#body.vx + DX * A#body.mass * Mag,
            vy = B#body.vy + DY * A#body.mass * Mag,
            vz = B#body.vz + DZ * A#body.mass * Mag}}.

%% Every pair (I, J) with I < J, in order.
pull([], _Dt) -> [];
pull([First | Rest], Dt) ->
    {Moved, Others} = lists:foldl(
                        fun(Other, {B, Done}) ->
                                {B2, Other2} = interact(B, Other, Dt),
                                {B2, [Other2 | Done]}
                        end, {First, []}, Rest),
    [Moved | pull(lists:reverse(Others), Dt)].

advance(Bodies, Dt) ->
    [B#body{x = B#body.x + Dt * B#body.vx,
            y = B#body.y + Dt * B#body.vy,
            z = B#body.z + Dt * B#body.vz} || B <- pull(Bodies, Dt)].

advance_steps(Bodies, 0) -> Bodies;
advance_steps(Bodies, Steps) -> advance_steps(advance(Bodies, 0.01), Steps - 1).

kernel(Steps) ->
    Start = offset_momentum(system()),
    Finish = advance_steps(Start, Steps),
    [round(energy(Start) * 1.0e9), round(energy(Finish) * 1.0e9)].

main(Args) ->
    Steps = case Args of
                [A | _] -> binary_to_integer(A);
                [] -> 500000
            end,
    kernel(Steps),
    Started = erlang:monotonic_time(nanosecond),
    Energies = kernel(Steps),
    Elapsed = erlang:monotonic_time(nanosecond) - Started,
    [io:format("~b~n", [E]) || E <- Energies],
    io:format("bench kernel_ns=~b~n", [Elapsed]).
