// A class per kind of node, each evaluating itself.
class Literal {
  constructor(value) {
    this.value = value;
  }

  evaluate(env, program) {
    return this.value;
  }
}

class Variable {
  constructor(name) {
    this.name = name;
  }

  evaluate(env, program) {
    return env.get(this.name);
  }
}

class Add {
  constructor(a, b) {
    this.a = a;
    this.b = b;
  }

  evaluate(env, program) {
    return this.a.evaluate(env, program) + this.b.evaluate(env, program);
  }
}

class Subtract {
  constructor(a, b) {
    this.a = a;
    this.b = b;
  }

  evaluate(env, program) {
    return this.a.evaluate(env, program) - this.b.evaluate(env, program);
  }
}

class Remainder {
  constructor(a, b) {
    this.a = a;
    this.b = b;
  }

  evaluate(env, program) {
    return this.a.evaluate(env, program) % this.b.evaluate(env, program);
  }
}

class Less {
  constructor(a, b) {
    this.a = a;
    this.b = b;
  }

  evaluate(env, program) {
    return this.a.evaluate(env, program) < this.b.evaluate(env, program) ? 1 : 0;
  }
}

class If {
  constructor(condition, yes, no) {
    this.condition = condition;
    this.yes = yes;
    this.no = no;
  }

  evaluate(env, program) {
    return this.condition.evaluate(env, program) !== 0
      ? this.yes.evaluate(env, program)
      : this.no.evaluate(env, program);
  }
}

class Call {
  constructor(name, args) {
    this.name = name;
    this.args = args;
  }

  evaluate(env, program) {
    const values = this.args.map((argument) => argument.evaluate(env, program));
    const { parameters, body } = program.get(this.name);
    return body.evaluate(new Map(parameters.map((name, i) => [name, values[i]])), program);
  }
}

function buildProgram() {
  const n = new Variable("n");
  const a = new Variable("a");
  const b = new Variable("b");
  return new Map([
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

function kernel(program, n) {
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
