#!/bin/sh
# What the device shows for an amount. Builds format_amount exactly as written in
# src/main.c, with the unit from src/apdu_constants.h, and checks the text.
# On the device, %llu comes from the SDK's snprintf (Makefile.standard_app).
#
#   sh tests/host/test_amount.sh
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
{
    printf '#include <stddef.h>\n#include <stdint.h>\n#include <stdio.h>\n#include <string.h>\n'
    grep '^#define SHISHA_ATOMS_PER_COIN' src/apdu_constants.h
    sed -n '/^void format_amount(/,/^}/p' src/main.c
    cat <<'EOF'
static int failures = 0;
static void expect(uint64_t atoms, const char *want) {
    char out[32];  /* the size of the app's display buffers */
    format_amount(out, sizeof(out), atoms);
    if (strcmp(out, want) != 0) {
        printf("FAIL %llu atoms: got \"%s\" want \"%s\"\n", (unsigned long long)atoms, out, want);
        failures++;
    } else {
        printf("ok   %llu atoms = %s\n", (unsigned long long)atoms, out);
    }
}
int main(void) {
    expect(0ULL, "0.00000000 coins");
    expect(1ULL, "0.00000001 coins");
    expect(10000ULL, "0.00010000 coins");
    expect(99999999ULL, "0.99999999 coins");
    expect(100000000ULL, "1.00000000 coins");
    expect(512345678ULL, "5.12345678 coins");
    expect(2100000000000000ULL, "21000000.00000000 coins");
    expect(UINT64_MAX, "184467440737.09551615 coins");
    return failures != 0;
}
EOF
} > "$tmp/test_amount.c"
cc -std=c99 -Wall -Wextra -Werror "$tmp/test_amount.c" -o "$tmp/test_amount"
"$tmp/test_amount"
