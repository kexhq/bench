// The spectral norm of the infinite matrix A, truncated to n×n, by the power
// method: ten rounds of multiplying by AᵀA.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

// (i + j)(i + j + 1) is even, so the integer division is exact.
static double entry(long i, long j) {
    return 1.0 / (double)((i + j) * (i + j + 1) / 2 + i + 1);
}

// out = A u, or Aᵀ u when `transpose`; each row's sum runs over j in order,
// as the spec fixes.
static void multiply(const double *u, double *out, long n, int transpose) {
    for (long i = 0; i < n; i++) {
        double sum = 0.0;
        for (long j = 0; j < n; j++) {
            sum = sum + (transpose ? entry(j, i) : entry(i, j)) * u[j];
        }
        out[i] = sum;
    }
}

static void times_at_a(const double *u, double *out, double *scratch, long n) {
    multiply(u, scratch, n, 0);
    multiply(scratch, out, n, 1);
}

static double dot(const double *a, const double *b, long n) {
    double sum = 0.0;
    for (long i = 0; i < n; i++) {
        sum = sum + a[i] * b[i];
    }
    return sum;
}

static double kernel(long n) {
    double *u = malloc(n * sizeof(double));
    double *v = malloc(n * sizeof(double));
    double *scratch = malloc(n * sizeof(double));
    for (long i = 0; i < n; i++) {
        u[i] = 1.0;
    }
    for (int round = 0; round < 10; round++) {
        times_at_a(u, v, scratch, n);
        times_at_a(v, u, scratch, n);
    }
    double result = sqrt(dot(u, v, n) / dot(v, v, n));
    free(u);
    free(v);
    free(scratch);
    return result;
}

// The run's answer, where the clock read after it could see it: the
// compiler must finish each run before the next clock read, and cannot drop
// the warmup.
double norm;

static long long monotonic_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 1000;
    norm = kernel(n);
    long long started = monotonic_ns();
    norm = kernel(n);
    long long elapsed = monotonic_ns() - started;
    printf("%.9f\n", norm);
    printf("bench kernel_ns=%lld\n", elapsed);
    return 0;
}
