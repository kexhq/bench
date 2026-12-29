// A class per kind of node, each evaluating itself.
type Environment = Map<string, number>;
type Program = Map<string, Definition>;

interface Expression {
  evaluate(env: Environment, program: Program): number;
}

interface Definition {
  parameters: string[];
  body: Expression;
}

class Literal implements Expression {
  value: number;

  constructor(value: number) {
    this.value = value;
  }

  evaluate(env: Environment, program: Program): number {
    return this.value;
  }
}

class Variable implements Expression {
  name: string;

  constructor(name: string) {
    this.name = name;
  }

  evaluate(env: Environment, program: Program): number {
    return env.get(this.name)!;
  }
}

class Add implements Expression {
  a: Expression;
  b: Expression;

  constructor(a: Expression, b: Expression) {
    this.a = a;
    this.b = b;
  }

  evaluate(env: Environment, program: Program): number {
    return this.a.evaluate(env, program) + this.b.evaluate(env, program);
  }
}

class Subtract implements Expression {
  a: Expression;
  b: Expression;

  constructor(a: Expression, b: Expression) {
    this.a = a;
    this.b = b;
  }

  evaluate(env: Environment, program: Program): number {
    return this.a.evaluate(env, program) - this.b.evaluate(env, program);
  }
}

class Remainder implements Expression {
  a: Expression;
  b: Expression;

  constructor(a: Expression, b: Expression) {
    this.a = a;
    this.b = b;
  }

  evaluate(env: Environment, program: Program): number {
    return this.a.evaluate(env, program) % this.b.evaluate(env, program);
  }
}

class Less implements Expression {
  a: Expression;
  b: Expression;

  constructor(a: Expression, b: Expression) {
    this.a = a;
    this.b = b;
  }

  evaluate(env: Environment, program: Program): number {
    return this.a.evaluate(env, program) < this.b.evaluate(env, program) ? 1 : 0;
  }
}

class If implements Expression {
  condition: Expression;
  yes: Expression;
  no: Expression;

  constructor(condition: Expression, yes: Expression, no: Expression) {
    this.condition = condition;
    this.yes = yes;
    this.no = no;
  }

  evaluate(env: Environment, program: Program): number {
    return this.condition.evaluate(env, program) !== 0
      ? this.yes.evaluate(env, program)
      : this.no.evaluate(env, program);
  }
}

class Call implements Expression {
  name: string;
  args: Expression[];

  constructor(name: string, args: Expression[]) {
    this.name = name;
    this.args = args;
  }

  evaluate(env: Environment, program: Program): number {
    const values = this.args.map((argument) => argument.evaluate(env, program));
    const { parameters, body } = program.get(this.name)!;
    return body.evaluate(new Map(parameters.map((name, i) => [name, values[i]])), program);
  }
}

function buildProgram(): Program {
  const n = new Variable("n");
  const a = new Variable("a");
  const b = new Variable("b");
  return new Map<string, Definition>([
    ["fib", {
      parameters: ["n"],
      body: new If(
        new Less(n, new Literal(2)),
        n,
        new Add(
          new Call("fib", [new Subtract(n, new Literal(1))]),
          new Call("fib", [new Subtract(n, new Literal(2))]),
        ),
      ),
    }],
    ["gcd", {
      parameters: ["a", "b"],
      body: new If(b, new Call("gcd", [b, new Remainder(a, b)]), a),
    }],
  ]);
}

function kernel(program: Program, n: number): number[] {
  const fib = new Call("fib", [new Literal(n)]).evaluate(new Map(), program);
  let divisors = 0;
  for (let i = 1; i <= 1000 * n; i++) {
    divisors += new Call("gcd", [new Literal(i), new Literal(360360)]).evaluate(new Map(), program);
  }
  return [fib, divisors];
}

const n = Number(process.argv[2] ?? 26);
const program = buildProgram();
kernel(program, n);
const started = process.hrtime.bigint();
const results = kernel(program, n);
const elapsed = process.hrtime.bigint() - started;
console.log(results.join("\n"));
console.log(`bench kernel_ns=${elapsed}`);
