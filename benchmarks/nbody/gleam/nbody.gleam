import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/result

const solar_mass = 39.47841760435743

const days_per_year = 365.24

type Body {
  Body(
    x: Float,
    y: Float,
    z: Float,
    vx: Float,
    vy: Float,
    vz: Float,
    mass: Float,
  )
}

fn body(
  x: Float,
  y: Float,
  z: Float,
  vx: Float,
  vy: Float,
  vz: Float,
  mass: Float,
) -> Body {
  Body(
    x:,
    y:,
    z:,
    vx: vx *. days_per_year,
    vy: vy *. days_per_year,
    vz: vz *. days_per_year,
    mass: mass *. solar_mass,
  )
}

fn system() -> List(Body) {
  [
    body(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0),
    body(
      4.8414314424647209e0,
      -1.16032004402742839e0,
      -1.03622044471123109e-01,
      1.66007664274403694e-03,
      7.69901118419740425e-03,
      -6.90460016972063023e-05,
      9.54791938424326609e-04,
    ),
    body(
      8.34336671824457987e0,
      4.12479856412430479e0,
      -4.03523417114321381e-01,
      -2.76742510726862411e-03,
      4.99852801234917238e-03,
      2.30417297573763929e-05,
      2.85885980666130812e-04,
    ),
    body(
      1.2894369562139131e1,
      -1.51111514016986312e1,
      -2.23307578892655734e-01,
      2.96460137564761618e-03,
      2.3784717395948095e-03,
      -2.96589568540237556e-05,
      4.36624404335156298e-05,
    ),
    body(
      1.53796971148509165e1,
      -2.59193146099879641e1,
      1.79258772950371181e-01,
      2.68067772490389322e-03,
      1.62824170038242295e-03,
      -9.5159225451971587e-05,
      5.15138902046611451e-05,
    ),
  ]
}

fn square_root(x: Float) -> Float {
  let assert Ok(root) = float.square_root(x)
  root
}

fn offset_momentum(bodies: List(Body)) -> List(Body) {
  let #(px, py, pz) =
    list.fold(bodies, #(0.0, 0.0, 0.0), fn(p, b) {
      #(p.0 +. b.vx *. b.mass, p.1 +. b.vy *. b.mass, p.2 +. b.vz *. b.mass)
    })
  case bodies {
    [] -> []
    [sun, ..planets] -> [
      Body(
        ..sun,
        vx: 0.0 -. px /. solar_mass,
        vy: 0.0 -. py /. solar_mass,
        vz: 0.0 -. pz /. solar_mass,
      ),
      ..planets
    ]
  }
}

fn energy(bodies: List(Body), e: Float) -> Float {
  case bodies {
    [] -> e
    [b, ..rest] -> {
      let kinetic =
        e +. 0.5 *. b.mass *. { b.vx *. b.vx +. b.vy *. b.vy +. b.vz *. b.vz }
      let with_potential =
        list.fold(rest, kinetic, fn(e, o) {
          let dx = b.x -. o.x
          let dy = b.y -. o.y
          let dz = b.z -. o.z
          e
          -. { b.mass *. o.mass }
          /. square_root(dx *. dx +. dy *. dy +. dz *. dz)
        })
      energy(rest, with_potential)
    }
  }
}

fn interact(a: Body, b: Body, dt: Float) -> #(Body, Body) {
  let dx = a.x -. b.x
  let dy = a.y -. b.y
  let dz = a.z -. b.z
  let d2 = dx *. dx +. dy *. dy +. dz *. dz
  let mag = dt /. { d2 *. square_root(d2) }
  #(
    Body(
      ..a,
      vx: a.vx -. dx *. b.mass *. mag,
      vy: a.vy -. dy *. b.mass *. mag,
      vz: a.vz -. dz *. b.mass *. mag,
    ),
    Body(
      ..b,
      vx: b.vx +. dx *. a.mass *. mag,
      vy: b.vy +. dy *. a.mass *. mag,
      vz: b.vz +. dz *. a.mass *. mag,
    ),
  )
}

/// Every pair (i, j) with i < j, in order.
fn pull(bodies: List(Body), dt: Float) -> List(Body) {
  case bodies {
    [] -> []
    [first, ..rest] -> {
      let #(moved, others) =
        list.map_fold(rest, first, fn(b, other) { interact(b, other, dt) })
      [moved, ..pull(others, dt)]
    }
  }
}

fn advance(bodies: List(Body), dt: Float) -> List(Body) {
  use b <- list.map(pull(bodies, dt))
  Body(..b, x: b.x +. dt *. b.vx, y: b.y +. dt *. b.vy, z: b.z +. dt *. b.vz)
}

fn advance_steps(bodies: List(Body), steps: Int) -> List(Body) {
  case steps {
    0 -> bodies
    _ -> advance_steps(advance(bodies, 0.01), steps - 1)
  }
}

fn kernel(steps: Int) -> List(Int) {
  let start = offset_momentum(system())
  let finish = advance_steps(start, steps)
  [
    float.round(energy(start, 0.0) *. 1.0e9),
    float.round(energy(finish, 0.0) *. 1.0e9),
  ]
}

pub fn main(args: List(String)) -> Nil {
  let steps = case args {
    [a, ..] -> int.parse(a) |> result.unwrap(500_000)
    [] -> 500_000
  }
  let _warmup = kernel(steps)
  let started = monotonic_time(1_000_000_000)
  let results = kernel(steps)
  let elapsed = monotonic_time(1_000_000_000) - started
  list.each(results, fn(n) { io.println(int.to_string(n)) })
  io.println("bench kernel_ns=" <> int.to_string(elapsed))
}

/// Gleam's own packages have no monotonic clock, so this is Erlang's, in
/// parts per second: a billion for nanoseconds.
@external(erlang, "erlang", "monotonic_time")
fn monotonic_time(parts_per_second: Int) -> Int
