/* SPDX-License-Identifier: MIT
 * Declarations for the freestanding runtime subset supplied by src/efi/entry.c.
 * V's generated C includes <string.h> via __has_include. */
#ifndef AEGIS_STRING_H
#define AEGIS_STRING_H
#include <stddef.h>
#include <stdint.h>

void *memcpy(void *dest, const void *src, size_t count);
void *memmove(void *dest, const void *src, size_t count);
void *memset(void *dest, int value, size_t count);
int memcmp(const void *left, const void *right, size_t count);
size_t strlen(const char *text);
int strcmp(const char *left, const char *right);
void *memdup(const void *src, size_t len);
int v_fixed_index(int index, int len);
uint64_t v_fixed_index_u64(uint64_t index, uint64_t len);
#endif
