defmodule NBody do
  @pi 3.141592653589793
  @solar_mass 4 * @pi * @pi
  @days_per_year 365.24

  defmodule Body do
    defstruct [:x, :y, :z, :vx, :vy, :vz, :mass]
  end

  defp body(x, y, z, vx, vy, vz, mass) do
    %Body{
      x: x, y: y, z: z,
      vx: vx * @days_per_year, vy: vy * @days_per_year, vz: vz * @days_per_year,
      mass: mass * @solar_mass
    }
  end

  defp system do
    [
      body(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0),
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
           5.15138902046611451e-05)
    ]
  end

  defp offset_momentum([sun | planets] = bodies) do
    {px, py, pz} =
      Enum.reduce(bodies, {0.0, 0.0, 0.0}, fn b, {px, py, pz} ->
        {px + b.vx * b.mass, py + b.vy * b.mass, pz + b.vz * b.mass}
      end)

    [%{sun | vx: 0 - px / @solar_mass, vy: 0 - py / @solar_mass, vz: 0 - pz / @solar_mass} | planets]
  end

  defp energy([]), do: 0.0

  defp energy([b | rest]) do
    kinetic = 0.5 * b.mass * (b.vx * b.vx + b.vy * b.vy + b.vz * b.vz)

    with_potential =
      Enum.reduce(rest, kinetic, fn o, e ->
        dx = b.x - o.x
        dy = b.y - o.y
        dz = b.z - o.z
        e - b.mass * o.mass / :math.sqrt(dx * dx + dy * dy + dz * dz)
      end)

    with_potential + energy(rest)
  end

  defp interact(a, b, dt) do
    dx = a.x - b.x
    dy = a.y - b.y
    dz = a.z - b.z
    d2 = dx * dx + dy * dy + dz * dz
    mag = dt / (d2 * :math.sqrt(d2))

    {%{a | vx: a.vx - dx * b.mass * mag, vy: a.vy - dy * b.mass * mag, vz: a.vz - dz * b.mass * mag},
     %{b | vx: b.vx + dx * a.mass * mag, vy: b.vy + dy * a.mass * mag, vz: b.vz + dz * a.mass * mag}}
  end

  # Every pair {i, j} with i < j, in order.
  defp pull([], _dt), do: []

  defp pull([first | rest], dt) do
    {moved, others} =
      Enum.reduce(rest, {first, []}, fn other, {b, done} ->
        {b2, other2} = interact(b, other, dt)
        {b2, [other2 | done]}
      end)

    [moved | pull(Enum.reverse(others), dt)]
  end

  defp advance(bodies, dt) do
    for b <- pull(bodies, dt) do
      %{b | x: b.x + dt * b.vx, y: b.y + dt * b.vy, z: b.z + dt * b.vz}
    end
  end

  def kernel(steps) do
    start = offset_momentum(system())
    finish = Enum.reduce(1..steps//1, start, fn _, bodies -> advance(bodies, 0.01) end)
    [round(energy(start) * 1.0e9), round(energy(finish) * 1.0e9)]
  end

  def main(args) do
    steps =
      case args do
        [a | _] -> String.to_integer(a)
        [] -> 500_000
      end

    kernel(steps)
    started = System.monotonic_time(:nanosecond)
    energies = kernel(steps)
    elapsed = System.monotonic_time(:nanosecond) - started
    Enum.each(energies, &IO.puts/1)
    IO.puts("bench kernel_ns=#{elapsed}")
  end
end
