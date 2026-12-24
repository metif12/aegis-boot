/* SPDX-License-Identifier: MIT
 * Freestanding UEFI PE entry shim. Sets up the minimal C runtime V's generated
 * translation unit expects and calls into V. */
#include "efi.h"

static EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *g_con_out;

void aegis_puts_ascii(uint8_t *text, uint64_t length) {
    if (g_con_out == 0 || text == 0) {
        return;
    }
    /* UEFI strings are NUL-terminated UCS-2: one CHAR16 per ASCII byte. */
    CHAR16 line[256];
    uint64_t n = length;
    if (n > 254) {
        n = 254;
    }
    uint64_t j = 0;
    for (uint64_t i = 0; i < n; i++) {
        uint8_t c = text[i];
        if (c == '\n') {
            line[j] = 0;
            g_con_out->OutputString(g_con_out, line);
            CHAR16 crlf[3] = { '\r', '\n', 0 };
            g_con_out->OutputString(g_con_out, crlf);
            j = 0;
            continue;
        }
        line[j++] = (CHAR16)c;
    }
    line[j] = 0;
    if (j > 0) {
        g_con_out->OutputString(g_con_out, line);
    }
}

EFI_STATUS EfiMain(EFI_HANDLE image_handle, EFI_SYSTEM_TABLE *system_table) {
    if (system_table == 0) {
        return 1;
    }
    g_con_out = system_table->ConOut;
    if (g_con_out != 0) {
        g_con_out->Reset(g_con_out);
    }
    return (EFI_STATUS)aegis_main(image_handle, system_table);
}

/* Minimal libc subset for V's freestanding C output. */
void *memcpy(void *dest, const void *src, size_t count) {
    unsigned char *d = (unsigned char *)dest;
    const unsigned char *s = (const unsigned char *)src;
    for (size_t i = 0; i < count; i++) {
        d[i] = s[i];
    }
    return dest;
}

void *memmove(void *dest, const void *src, size_t count) {
    unsigned char *d = (unsigned char *)dest;
    const unsigned char *s = (const unsigned char *)src;
    if (d < s) {
        for (size_t i = 0; i < count; i++) {
            d[i] = s[i];
        }
    } else {
        for (size_t i = count; i > 0; i--) {
            d[i - 1] = s[i - 1];
        }
    }
    return dest;
}

void *memset(void *dest, int value, size_t count) {
    unsigned char *d = (unsigned char *)dest;
    for (size_t i = 0; i < count; i++) {
        d[i] = (unsigned char)value;
    }
    return dest;
}

int memcmp(const void *left, const void *right, size_t count) {
    const unsigned char *a = (const unsigned char *)left;
    const unsigned char *b = (const unsigned char *)right;
    for (size_t i = 0; i < count; i++) {
        if (a[i] != b[i]) {
            return (int)a[i] - (int)b[i];
        }
    }
    return 0;
}

size_t strlen(const char *text) {
    size_t n = 0;
    while (text[n] != 0) {
        n++;
    }
    return n;
}

int strcmp(const char *left, const char *right) {
    while (*left != 0 && *left == *right) {
        left++;
        right++;
    }
    return (int)(unsigned char)*left - (int)(unsigned char)*right;
}
