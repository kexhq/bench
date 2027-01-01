// Starts, greets, and stops: what starting a native program costs.
#include <stdio.h>

int main(int argc, char **argv) {
    printf("hello %s\n", argc > 1 ? argv[1] : "world");
    printf("bench kernel_ns=0\n");
    return 0;
}
