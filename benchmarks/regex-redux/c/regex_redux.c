// The Benchmarks Game's regex-redux variants, on PCRE2 with its JIT: what C
// programs use where the speed of regular expressions matters.
#define PCRE2_CODE_UNIT_WIDTH 8
#include <pcre2.h>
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

struct pattern {
    pcre2_code *code;
    pcre2_match_data *match;
};

static struct pattern compile(const char *source) {
    int error;
    PCRE2_SIZE at;
    struct pattern pattern;
    pattern.code = pcre2_compile((PCRE2_SPTR)source, PCRE2_ZERO_TERMINATED, 0, &error, &at, NULL);
    if (!pattern.code) {
        fprintf(stderr, "cannot compile %s\n", source);
        exit(1);
    }
    // Where there is no JIT, matching falls back to the interpreter.
    pcre2_jit_compile(pattern.code, PCRE2_JIT_COMPLETE);
    pattern.match = pcre2_match_data_create_from_pattern(pattern.code, NULL);
    if (!pattern.match) abort();
    return pattern;
}

static void release(struct pattern *pattern) {
    pcre2_match_data_free(pattern->match);
    pcre2_code_free(pattern->code);
}

// The start and end of the next match from `from` on, or NULL.
static const PCRE2_SIZE *next_match(struct pattern *pattern, const char *text, size_t from,
                                    size_t length) {
    int found = pcre2_match(pattern->code, (PCRE2_SPTR)text, length, from, 0, pattern->match, NULL);
    return found > 0 ? pcre2_get_ovector_pointer(pattern->match) : NULL;
}

static long match_count(const char *text, size_t length, const char *source) {
    struct pattern pattern = compile(source);
    const PCRE2_SIZE *match;
    long count = 0;
    for (size_t at = 0; (match = next_match(&pattern, text, at, length)); at = match[1]) count++;
    release(&pattern);
    return count;
}

// `text` with every match of `source` replaced; the caller frees it.
static char *replace_all(const char *text, size_t length, const char *source,
                         const char *replacement) {
    struct pattern pattern = compile(source);
    const PCRE2_SIZE *match;
    size_t inserted = strlen(replacement), used = 0, at = 0;
    // No match here is shorter than its replacement.
    char *result = malloc(length + 1);
    if (!result) abort();
    while ((match = next_match(&pattern, text, at, length))) {
        size_t before = match[0] - at;
        memcpy(result + used, text + at, before);
        memcpy(result + used + before, replacement, inserted);
        used += before + inserted;
        at = match[1];
    }
    memcpy(result + used, text + at, length - at + 1);
    release(&pattern);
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
