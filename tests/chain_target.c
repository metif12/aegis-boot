/* SPDX-License-Identifier: MIT
 * Minimal UEFI application used to verify Aegis's chainload path. */
#include <stdint.h>

typedef struct simple_text_output simple_text_output;
struct simple_text_output {
    uint64_t Reset;
    uint64_t OutputString;
    uint64_t rest[8];
};

typedef struct {
    uint64_t Signature;
    uint32_t Revision;
    uint32_t HeaderSize;
    uint32_t CRC32;
    uint32_t Reserved;
    void *FirmwareVendor;
    uint32_t FirmwareRevision;
    void *ConsoleInHandle;
    void *ConIn;
    void *ConsoleOutHandle;
    simple_text_output *ConOut;
} system_table_head;

uint64_t EfiMain(void *image_handle, system_table_head *st) {
    (void)image_handle;
    if (st && st->ConOut) {
        uint16_t msg[] = { 'C', 'H', 'A', 'I', 'N', 'L', 'O', 'A', 'D', ' ', 'O', 'K', '\r', '\n', 0 };
        ((uint64_t (*)(simple_text_output *, const uint16_t *))st->ConOut->OutputString)(st->ConOut, msg);
    }
    return 0;
}
