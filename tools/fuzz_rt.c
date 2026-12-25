/* SPDX-License-Identifier: MIT
 * Minimal V runtime helpers required by V-generated parsers in the ASan/UBSan
 * fuzz harness (mirrors src/efi/entry.c, without UEFI dependencies). */
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

int v_fixed_index(int index, int len) {
    if (index < 0 || index >= len) {
        return 0;
    }
    return index;
}

uint64_t v_fixed_index_u64(uint64_t index, uint64_t len) {
    if (index >= len) {
        return 0;
    }
    return index;
}

void *memdup(const void *src, size_t len) {
    void *dst = malloc(len ? len : 1);
    if (dst != 0 && len > 0) {
        memcpy(dst, src, len);
    }
    return dst;
}

void *memdup_noscan(const void *src, size_t len) {
    return memdup(src, len);
}
