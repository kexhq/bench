# A class per kind of node, each evaluating itself.
import sys
import time


class Number:
    __slots__ = ("value",)

    def __init__(self, value):
        self.value = value

    def evaluate(self, env, program):
        return self.value


class Variable:
    __slots__ = ("name",)

    def __init__(self, name):
        self.name = name

    def evaluate(self, env, program):
        return env[self.name]


class Add:
    __slots__ = ("a", "b")

    def __init__(self, a, b):
        self.a = a
        self.b = b

    def evaluate(self, env, program):
        return self.a.evaluate(env, program) + self.b.evaluate(env, program)


class Subtract:
    __slots__ = ("a", "b")

    def __init__(self, a, b):
        self.a = a
        self.b = b

    def evaluate(self, env, program):
        return self.a.evaluate(env, program) - self.b.evaluate(env, program)


class Remainder:
    __slots__ = ("a", "b")

    def __init__(self, a, b):
        self.a = a
        self.b = b

    def evaluate(self, env, program):
        return self.a.evaluate(env, program) % self.b.evaluate(env, program)


class Less:
    __slots__ = ("a", "b")

    def __init__(self, a, b):
        self.a = a
        self.b = b

    def evaluate(self, env, program):
        return 1 if self.a.evaluate(env, program) < self.b.evaluate(env, program) else 0


class If:
    __slots__ = ("condition", "yes", "no")

    def __init__(self, condition, yes, no):
        self.condition = condition
        self.yes = yes
        self.no = no

    def evaluate(self, env, program):
        if self.condition.evaluate(env, program) != 0:
            return self.yes.evaluate(env, program)
        return self.no.evaluate(env, program)


class Call:
    __slots__ = ("name", "arguments")

    def __init__(self, name, arguments):
        self.name = name
        self.arguments = arguments

    def evaluate(self, env, program):
        values = [argument.evaluate(env, program) for argument in self.arguments]
        function = program[self.name]
        return function.body.evaluate(dict(zip(function.parameters, values)), program)


class Function:
    __slots__ = ("parameters", "body")

    def __init__(self, parameters, body):
        self.parameters = parameters
        self.body = body


def build_program():
    n, a, b = Variable("n"), Variable("a"), Variable("b")
    return {
        "fib": Function(
            ["n"],
            If(
                Less(n, Number(2)),
                n,
                Add(
                    Call("fib", [Subtract(n, Number(1))]),
                    Call("fib", [Subtract(n, Number(2))]),
                ),
            ),
        ),
        "gcd": Function(["a", "b"], If(b, Call("gcd", [b, Remainder(a, b)]), a)),
    }


def kernel(program, n):
    fib = Call("fib", [Number(n)]).evaluate({}, program)
    divisors = sum(
        Call("gcd", [Number(i), Number(360360)]).evaluate({}, program)
        for i in range(1, 1000 * n + 1)
    )
    return [fib, divisors]


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 26
    program = build_program()
    kernel(program, n)
    started = time.perf_counter_ns()
    results = kernel(program, n)
    elapsed = time.perf_counter_ns() - started
    print(*results, sep="\n")
    print(f"bench kernel_ns={elapsed}")


main()
