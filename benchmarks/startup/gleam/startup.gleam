import gleam/io

/// Starts, greets, and stops: what starting the runtime costs.
pub fn main(args: List(String)) -> Nil {
  let name = case args {
    [a, ..] -> a
    [] -> "world"
  }
  io.println("hello " <> name)
  io.println("bench kernel_ns=0")
}
