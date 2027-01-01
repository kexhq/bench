// The Benchmarks Game's regex-redux variants, on the C library's own regular
// expressions (POSIX regex.h).
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define VARIANTS 9

static const char *const variants[VARIANTS] = {
    "agggtaaa|tttaccct",
    "[cgt]gggtaaa|tttaccc[acg]",
    "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct",
    "agg[act]taaa|ttta[agt]cct",
    "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct",
    "agggta[cgt]a|t[acg]taccct",
    "agggtaa[cgt]|[acg]ttaccct",
};

// `count` letters of a, c, g and t from the Benchmarks Game's generator.
static char *sequence(size_t count) {
    char *letters = malloc(count + 1);
    if (!letters) abort();
    long seed = 42;
    for (size_t i = 0; i < count; i++) {
        seed = (seed * 3877 + 29573) % 139968;
        letters[i] = "acgt"[seed * 4 / 139968];
    }
    letters[count] = '\0';
    return letters;
}

static regex_t compile(const char *source) {
    regex_t pattern;
    if (regcomp(&pattern, source, REG_EXTENDED) != 0) {
        fprintf(stderr, "cannot compile %s\n", source);
        exit(1);
    }
    return pattern;
}

// The next match in text[from, length). REG_STARTEND, which glibc and the
// BSDs have, saves measuring the rest of the text for every match.
static int next_match(const regex_t *pattern, const char *text, size_t from, size_t length,
                      regmatch_t *match) {
    match->rm_so = (regoff_t)from;
    match->rm_eo = (regoff_t)length;
    return regexec(pattern, text, 1, match, REG_STARTEND) == 0;
}

static long match_count(const char *text, size_t length, const char *source) {
    regex_t pattern = compile(source);
    regmatch_t match;
    long count = 0;
    for (size_t at = 0; next_match(&pattern, text, at, length, &match); at = (size_t)match.rm_eo) {
        count++;
    }
    regfree(&pattern);
    return count;
}

// `text` with every match of `source` replaced; the caller frees it.
static char *replace_all(const char *text, size_t length, const char *source,
                         const char *replacement) {
    regex_t pattern = compile(source);
    regmatch_t match;
    size_t inserted = strlen(replacement), used = 0, at = 0;
    // No match here is shorter than its replacement.
    char *result = malloc(length + 1);
    if (!result) abort();
    while (next_match(&pattern, text, at, length, &match)) {
        size_t before = (size_t)match.rm_so - at;
        memcpy(result + used, text + at, before);
        memcpy(result + used + before, replacement, inserted);
        used += before + inserted;
        at = (size_t)match.rm_eo;
    }
    memcpy(result + used, text + at, length - at + 1);
    regfree(&pattern);
    return result;
}

static void kernel(const char *text, size_t length, long results[VARIANTS + 1]) {
    for (int i = 0; i < VARIANTS; i++) results[i] = match_count(text, length, variants[i]);
    char *replaced = replace_all(text, length, "a[cg]t|t[cg]a", "<>");
    results[VARIANTS] = (long)strlen(replaced);
    free(replaced);
}

// Visible outside this file, so that the warmup cannot be dropped.
long results[VARIANTS + 1];

static long long monotonic_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}

int main(int argc, char **argv) {
    size_t count = argc > 1 ? (size_t)atol(argv[1]) : 500000;
    char *text = sequence(count);
    kernel(text, count, results);
    long long started = monotonic_ns();
    kernel(text, count, results);
    long long elapsed = monotonic_ns() - started;
    for (int i = 0; i < VARIANTS; i++) printf("%s %ld\n", variants[i], results[i]);
    printf("%ld\n", results[VARIANTS]);
    printf("bench kernel_ns=%lld\n", elapsed);
    free(text);
    return 0;
}
