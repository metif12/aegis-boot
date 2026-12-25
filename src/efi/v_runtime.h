/* SPDX-License-Identifier: MIT
 * Prototypes for V-generated runtime helper calls (defined in src/efi/entry.c).
 * Force-included so C11 never sees an implicit declaration. */
#ifndef AEGIS_V_RUNTIME_H
#define AEGIS_V_RUNTIME_H
#include <stddef.h>
#include <stdint.h>
int v_fixed_index(int index, int len);
uint64_t v_fixed_index_u64(uint64_t index, uint64_t len);
void *memdup(const void *src, size_t len);
void *memdup_noscan(const void *src, size_t len);
#endif
