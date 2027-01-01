// Builds a text line by line, then takes it apart again.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

struct text {
    char *bytes;
    size_t length, capacity;
};

static void append(struct text *text, const char *piece, size_t length) {
    if (text->length + length + 1 > text->capacity) {
        text->capacity = (text->length + length + 1) * 2;
        text->bytes = realloc(text->bytes, text->capacity);
        if (!text->bytes) abort();
    }
    memcpy(text->bytes + text->length, piece, length);
    text->length += length;
    text->bytes[text->length] = '\0';
}

static void kernel(long count, long long results[3]) {
    struct text text = {0};
    append(&text, "", 0);
    for (long long i = 0; i < count; i++) {
        char line[64];
        int length = snprintf(line, sizeof line, "%sitem-%lld:%lld", i ? "\n" : "", i, (i * i) % 1000);
        append(&text, line, (size_t)length);
    }

    long long total = 0, named = 0;
    char *rest = text.bytes;
    while (rest) {
        char *name = rest;
        char *end = strchr(rest, '\n');
        if (end) *end = '\0';
        rest = end ? end + 1 : NULL;
        char *number = strchr(name, ':');
        if (!number) continue;
        *number = '\0';
        total += strtol(number + 1, NULL, 10);
        if (strstr(name, "99")) named++;
    }

    results[0] = (long long)text.length;
    results[1] = total;
    results[2] = named;
    free(text.bytes);
}

// Visible outside this file, so that the warmup cannot be dropped.
long long results[3];

static long long monotonic_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}

int main(int argc, char **argv) {
    long count = argc > 1 ? atol(argv[1]) : 300000;
    kernel(count, results);
    long long started = monotonic_ns();
    kernel(count, results);
    long long elapsed = monotonic_ns() - started;
    printf("%lld\n%lld\n%lld\n", results[0], results[1], results[2]);
    printf("bench kernel_ns=%lld\n", elapsed);
    return 0;
}
