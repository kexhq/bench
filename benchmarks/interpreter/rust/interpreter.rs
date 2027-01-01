// A tree-walking interpreter: an enum per syntax tree, and `match`.
use std::collections::HashMap;
use std::hint::black_box;
use std::time::Instant;

enum Expression {
    Number(i64),
    Variable(String),
    Add(Box<Expression>, Box<Expression>),
    Subtract(Box<Expression>, Box<Expression>),
    Remainder(Box<Expression>, Box<Expression>),
    Less(Box<Expression>, Box<Expression>),
    If(Box<Expression>, Box<Expression>, Box<Expression>),
    Call(String, Vec<Expression>),
}

use Expression::*;

struct Definition {
    parameters: Vec<String>,
    body: Expression,
}

type Program = HashMap<String, Definition>;
type Environment<'a> = HashMap<&'a str, i64>;

fn evaluate(expression: &Expression, environment: &Environment, program: &Program) -> i64 {
    let value = |e: &Expression| evaluate(e, environment, program);
    match expression {
        Number(n) => *n,
        Variable(name) => environment[name.as_str()],
        Add(a, b) => value(a) + value(b),
        Subtract(a, b) => value(a) - value(b),
        Remainder(a, b) => value(a) % value(b),
        Less(a, b) => i64::from(value(a) < value(b)),
        If(condition, yes, no) => value(if value(condition) != 0 { yes } else { no }),
        Call(name, arguments) => {
            let definition = &program[name];
            let inner = definition
                .parameters
                .iter()
                .map(String::as_str)
                .zip(arguments.iter().map(value))
                .collect();
            evaluate(&definition.body, &inner, program)
        }
    }
}

fn variable(name: &str) -> Expression {
    Variable(name.to_string())
}

fn call(name: &str, arguments: Vec<Expression>) -> Expression {
    Call(name.to_string(), arguments)
}

fn build_program() -> Program {
    let smaller = |by| Subtract(Box::new(variable("n")), Box::new(Number(by)));
    let fib = If(
        Box::new(Less(Box::new(variable("n")), Box::new(Number(2)))),
        Box::new(variable("n")),
        Box::new(Add(
            Box::new(call("fib", vec![smaller(1)])),
            Box::new(call("fib", vec![smaller(2)])),
        )),
    );
    let remainder = Remainder(Box::new(variable("a")), Box::new(variable("b")));
    let gcd = If(
        Box::new(variable("b")),
        Box::new(call("gcd", vec![variable("b"), remainder])),
        Box::new(variable("a")),
    );
    HashMap::from([
        ("fib".to_string(), Definition { parameters: vec!["n".to_string()], body: fib }),
        (
            "gcd".to_string(),
            Definition { parameters: vec!["a".to_string(), "b".to_string()], body: gcd },
        ),
    ])
}

fn kernel(program: &Program, n: i64) -> [i64; 2] {
    let empty = Environment::new();
    let fib = evaluate(&call("fib", vec![Number(n)]), &empty, program);
    let divisors = (1..=1000 * n)
        .map(|i| evaluate(&call("gcd", vec![Number(i), Number(360360)]), &empty, program))
        .sum();
    [fib, divisors]
}

fn main() {
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|a| a.parse().ok())
        .unwrap_or(26);
    let program = build_program();
    black_box(kernel(&program, black_box(n)));
    let started = Instant::now();
    let results = black_box(kernel(&program, black_box(n)));
    let elapsed = started.elapsed().as_nanos();
    println!("{}\n{}", results[0], results[1]);
    println!("bench kernel_ns={elapsed}");
}
