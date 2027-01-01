// Insert, update, delete and look up on one large hash table. C's library has
// no map, so this is the one a C program would carry: open addressing with
// linear probing, doubled when it is half full.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

struct slot {
    int64_t key, value;
    bool used;
};

struct map {
    struct slot *slots;
    size_t capacity, count; // capacity is a power of two
};

static struct map map_new(size_t capacity) {
    struct map map = {calloc(capacity, sizeof(struct slot)), capacity, 0};
    if (!map.slots) abort();
    return map;
}

static size_t home(const struct map *map, int64_t key) {
    uint64_t hash = (uint64_t)key * 0x9E3779B97F4A7C15u;
    return (size_t)(hash ^ (hash >> 32)) & (map->capacity - 1);
}

// The slot holding `key`, or the free one where it would go.
static struct slot *find(const struct map *map, int64_t key) {
    size_t i = home(map, key);
    while (map->slots[i].used && map->slots[i].key != key) {
        i = (i + 1) & (map->capacity - 1);
    }
    return &map->slots[i];
}

static void put(struct map *map, int64_t key, int64_t value) {
    struct slot *slot = find(map, key);
    if (slot->used) {
        slot->value = value;
        return;
    }
    if ((map->count + 1) * 2 > map->capacity) {
        struct map larger = map_new(map->capacity * 2);
        for (size_t i = 0; i < map->capacity; i++) {
            if (map->slots[i].used) *find(&larger, map->slots[i].key) = map->slots[i];
        }
        larger.count = map->count;
        free(map->slots);
        *map = larger;
        slot = find(map, key);
    }
    *slot = (struct slot){key, value, true};
    map->count++;
}

static void delete(struct map *map, int64_t key) {
    struct slot *slot = find(map, key);
    if (!slot->used) return;
    size_t mask = map->capacity - 1;
    size_t hole = (size_t)(slot - map->slots);
    // Moves back each later entry of the run that the hole would cut off.
    for (size_t i = (hole + 1) & mask; map->slots[i].used; i = (i + 1) & mask) {
        if (((i - home(map, map->slots[i].key)) & mask) >= ((i - hole) & mask)) {
            map->slots[hole] = map->slots[i];
            hole = i;
        }
    }
    map->slots[hole].used = false;
    map->count--;
}

static void kernel(int64_t count, long long results[2]) {
    struct map map = map_new(16);
    for (int64_t i = 0; i < count; i++) put(&map, (i * 7919) % count, i);
    for (int64_t i = 0; i < 2 * count; i++) {
        struct slot *slot = find(&map, (i * 31) % count);
        if (slot->used) slot->value += i % 7;
    }
    for (int64_t i = 0; i <= (count - 1) / 3; i++) delete(&map, i * 3);
    int64_t total = 0;
    for (int64_t i = 0; i < count; i++) {
        const struct slot *slot = find(&map, (i * 13) % count);
        if (slot->used) total += slot->value;
    }
    results[0] = (long long)map.count;
    results[1] = total;
    free(map.slots);
}

// Visible outside this file, so that the warmup cannot be dropped.
long long results[2];

static long long monotonic_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}

int main(int argc, char **argv) {
    int64_t count = argc > 1 ? atol(argv[1]) : 200000;
    kernel(count, results);
    long long started = monotonic_ns();
    kernel(count, results);
    long long elapsed = monotonic_ns() - started;
    printf("%lld\n%lld\n", results[0], results[1]);
    printf("bench kernel_ns=%lld\n", elapsed);
    return 0;
}
