#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#define PI 3.141592653589793
#define SOLAR_MASS (4 * PI * PI)
#define DAYS_PER_YEAR 365.24
#define BODIES 5

struct body {
    double x, y, z, vx, vy, vz, mass;
};

static void make_system(struct body bodies[BODIES]) {
    const double data[BODIES][7] = {
        {0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0},
        {4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01,
         1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05,
         9.54791938424326609e-04},
        {8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01,
         -2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05,
         2.85885980666130812e-04},
        {1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01,
         2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05,
         4.36624404335156298e-05},
        {1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01,
         2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05,
         5.15138902046611451e-05},
    };
    for (int i = 0; i < BODIES; i++) {
        bodies[i] = (struct body){data[i][0], data[i][1], data[i][2],
                                  data[i][3] * DAYS_PER_YEAR, data[i][4] * DAYS_PER_YEAR,
                                  data[i][5] * DAYS_PER_YEAR, data[i][6] * SOLAR_MASS};
    }
}

static void offset_momentum(struct body bodies[BODIES]) {
    double px = 0.0, py = 0.0, pz = 0.0;
    for (int i = 0; i < BODIES; i++) {
        px = px + bodies[i].vx * bodies[i].mass;
        py = py + bodies[i].vy * bodies[i].mass;
        pz = pz + bodies[i].vz * bodies[i].mass;
    }
    bodies[0].vx = 0 - px / SOLAR_MASS;
    bodies[0].vy = 0 - py / SOLAR_MASS;
    bodies[0].vz = 0 - pz / SOLAR_MASS;
}

static double energy(const struct body bodies[BODIES]) {
    double e = 0.0;
    for (int i = 0; i < BODIES; i++) {
        const struct body *b = &bodies[i];
        e = e + 0.5 * b->mass * (b->vx * b->vx + b->vy * b->vy + b->vz * b->vz);
        for (int j = i + 1; j < BODIES; j++) {
            const struct body *o = &bodies[j];
            double dx = b->x - o->x, dy = b->y - o->y, dz = b->z - o->z;
            e = e - (b->mass * o->mass) / sqrt(dx * dx + dy * dy + dz * dz);
        }
    }
    return e;
}

static void advance(struct body bodies[BODIES], double dt) {
    for (int i = 0; i < BODIES; i++) {
        struct body *a = &bodies[i];
        for (int j = i + 1; j < BODIES; j++) {
            struct body *b = &bodies[j];
            double dx = a->x - b->x, dy = a->y - b->y, dz = a->z - b->z;
            double d2 = dx * dx + dy * dy + dz * dz;
            double mag = dt / (d2 * sqrt(d2));
            a->vx = a->vx - dx * b->mass * mag;
            a->vy = a->vy - dy * b->mass * mag;
            a->vz = a->vz - dz * b->mass * mag;
            b->vx = b->vx + dx * a->mass * mag;
            b->vy = b->vy + dy * a->mass * mag;
            b->vz = b->vz + dz * a->mass * mag;
        }
    }
    for (int i = 0; i < BODIES; i++) {
        bodies[i].x = bodies[i].x + dt * bodies[i].vx;
        bodies[i].y = bodies[i].y + dt * bodies[i].vy;
        bodies[i].z = bodies[i].z + dt * bodies[i].vz;
    }
}

static void kernel(long steps, long long energies[2]) {
    struct body bodies[BODIES];
    make_system(bodies);
    offset_momentum(bodies);
    energies[0] = llround(energy(bodies) * 1e9);
    for (long i = 0; i < steps; i++) {
        advance(bodies, 0.01);
    }
    energies[1] = llround(energy(bodies) * 1e9);
}

// The run's answer, where the clock read after it could see it: the
// compiler must finish each run before the next clock read, and cannot drop
// the warmup.
long long energies[2];

static long long monotonic_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}

int main(int argc, char **argv) {
    long steps = argc > 1 ? atol(argv[1]) : 500000;
    kernel(steps, energies);
    long long started = monotonic_ns();
    kernel(steps, energies);
    long long elapsed = monotonic_ns() - started;
    printf("%lld\n%lld\n", energies[0], energies[1]);
    printf("bench kernel_ns=%lld\n", elapsed);
    return 0;
}
