// A tree-walking interpreter over a tagged union. C's library has no map:
// functions and environments are arrays of names and values, searched by
// comparing the names, as small tables in C programs are.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum kind { NUMBER, VARIABLE, ADD, SUBTRACT, REMAINDER, LESS, IF, CALL };

#define MAX_PARAMETERS 4

struct expression {
    enum kind kind;
    union {
        long long value;
        const char *name;
        struct { const struct expression *a, *b; } pair;
        struct { const struct expression *condition, *yes, *no; } branch;
        struct {
            const char *name;
            int count;
            const struct expression *arguments[MAX_PARAMETERS];
        } call;
    } as;
};

struct definition {
    const char *name;
    int count;
    const char *parameters[MAX_PARAMETERS];
    const struct expression *body;
};

struct program {
    int count;
    const struct definition *definitions;
};

struct binding {
    const char *name;
    long long value;
};

struct environment {
    int count;
    struct binding bindings[MAX_PARAMETERS];
};

static long long lookup(const struct environment *environment, const char *name) {
    for (int i = 0; i < environment->count; i++) {
        if (strcmp(environment->bindings[i].name, name) == 0) return environment->bindings[i].value;
    }
    return 0;
}

static const struct definition *definition_of(const struct program *program, const char *name) {
    for (int i = 0; i < program->count; i++) {
        if (strcmp(program->definitions[i].name, name) == 0) return &program->definitions[i];
    }
    fprintf(stderr, "no function %s\n", name);
    exit(1);
}

static long long evaluate(const struct expression *e, const struct environment *environment,
                          const struct program *program) {
    switch (e->kind) {
    case NUMBER:
        return e->as.value;
    case VARIABLE:
        return lookup(environment, e->as.name);
    case ADD: {
        long long a = evaluate(e->as.pair.a, environment, program);
        return a + evaluate(e->as.pair.b, environment, program);
    }
    case SUBTRACT: {
        long long a = evaluate(e->as.pair.a, environment, program);
        return a - evaluate(e->as.pair.b, environment, program);
    }
    case REMAINDER: {
        long long a = evaluate(e->as.pair.a, environment, program);
        return a % evaluate(e->as.pair.b, environment, program);
    }
    case LESS: {
        long long a = evaluate(e->as.pair.a, environment, program);
        return a < evaluate(e->as.pair.b, environment, program);
    }
    case IF:
        return evaluate(evaluate(e->as.branch.condition, environment, program) != 0
                            ? e->as.branch.yes
                            : e->as.branch.no,
                        environment, program);
    case CALL: {
        long long values[MAX_PARAMETERS];
        for (int i = 0; i < e->as.call.count; i++) {
            values[i] = evaluate(e->as.call.arguments[i], environment, program);
        }
        const struct definition *definition = definition_of(program, e->as.call.name);
        struct environment inner = {.count = definition->count};
        for (int i = 0; i < definition->count; i++) {
            inner.bindings[i] = (struct binding){definition->parameters[i], values[i]};
        }
        return evaluate(definition->body, &inner, program);
    }
    }
    return 0;
}

#define EXPRESSION(...) (&(const struct expression){__VA_ARGS__})
#define NUM(n) EXPRESSION(.kind = NUMBER, .as.value = (n))
#define VAR(n) EXPRESSION(.kind = VARIABLE, .as.name = (n))
#define PAIR(k, x, y) EXPRESSION(.kind = (k), .as.pair = {(x), (y)})
#define WHEN(c, y, n) EXPRESSION(.kind = IF, .as.branch = {(c), (y), (n)})
#define CALL1(f, x) EXPRESSION(.kind = CALL, .as.call = {(f), 1, {(x)}})
#define CALL2(f, x, y) EXPRESSION(.kind = CALL, .as.call = {(f), 2, {(x), (y)}})

static void kernel(const struct program *program, long long n, long long results[2]) {
    const struct environment empty = {0};
    results[0] = evaluate(CALL1("fib", NUM(n)), &empty, program);
    long long divisors = 0;
    for (long long i = 1; i <= 1000 * n; i++) {
        divisors += evaluate(CALL2("gcd", NUM(i), NUM(360360)), &empty, program);
    }
    results[1] = divisors;
}

// Visible outside this file, so that the warmup cannot be dropped.
long long results[2];

static long long monotonic_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}

int main(int argc, char **argv) {
    long long n = argc > 1 ? atoll(argv[1]) : 26;
    const struct definition definitions[] = {
        {"fib", 1, {"n"},
         WHEN(PAIR(LESS, VAR("n"), NUM(2)), VAR("n"),
              PAIR(ADD, CALL1("fib", PAIR(SUBTRACT, VAR("n"), NUM(1))),
                   CALL1("fib", PAIR(SUBTRACT, VAR("n"), NUM(2)))))},
        {"gcd", 2, {"a", "b"},
         WHEN(VAR("b"), CALL2("gcd", VAR("b"), PAIR(REMAINDER, VAR("a"), VAR("b"))), VAR("a"))},
    };
    const struct program program = {2, definitions};
    kernel(&program, n, results);
    long long started = monotonic_ns();
    kernel(&program, n, results);
    long long elapsed = monotonic_ns() - started;
    printf("%lld\n%lld\n", results[0], results[1]);
    printf("bench kernel_ns=%lld\n", elapsed);
    return 0;
}
