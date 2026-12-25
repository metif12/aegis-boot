/* SPDX-License-Identifier: MIT
 * Deterministic ASan/UBSan fuzz driver for the V-generated core parsers.
 * Feeds 5000 structured + mutated buffers to aegis_fuzz_once; sanitizer
 * failures abort the process with a nonzero exit code. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

extern void aegis_fuzz_once(const uint8_t *buf, uint64_t len);

static uint64_t next_rand(uint64_t *state) {
    *state ^= *state << 13;
    *state ^= *state >> 7;
    *state ^= *state << 17;
    return *state;
}

int main(void) {
    static uint8_t buf[4096];
    uint64_t rng = 0x9e3779b97f4a7c15ULL;
    memset(buf, 0, sizeof(buf));
    memcpy(buf, "AEGIS\nMFT1", 10);
    buf[8] = 1;
    buf[16] = 96;
    buf[32] = 1;
    buf[40] = 0x34;

    for (int case_i = 0; case_i < 5000; case_i++) {
        uint64_t len = next_rand(&rng) % 1024;
        int mutations = 1 + (int)(next_rand(&rng) % 12);
        for (int m = 0; m < mutations; m++) {
            uint64_t off = next_rand(&rng) % (len + 1);
            if (off < sizeof(buf)) {
                buf[off] = (uint8_t)next_rand(&rng);
            }
        }
        aegis_fuzz_once(buf, len);
    }
    puts("ASAN_UBSAN_FUZZ_PASS");
    return 0;
}
