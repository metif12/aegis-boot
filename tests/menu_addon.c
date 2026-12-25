/* SPDX-License-Identifier: MIT
 * Signed graphical menu addon (first consumer of the Aegis addon ABI).
 * Draws a GOP framebuffer menu using geometry supplied by Layer 0, reads a
 * selection from UEFI ConIn ('1' kernel / '2' chainload, default kernel), and
 * returns the choice through the narrow select_payload API. */
#include "../src/efi/efi.h"

const EFI_GUID aegis_guid_addon_api =
    EFI_GUID(0x3A9D4F16, 0xB7E2, 0x4C81, 0x9A, 0x35, 0x6F, 0x1D, 0x2E, 0x8B, 0x44, 0xA7);

typedef struct {
    EFI_STATUS (*Reset)(void *This, BOOLEAN ExtendedVerification);
    EFI_STATUS (*ReadKeyStroke)(void *This, uint32_t *Key);
    EFI_EVENT WaitForKey;
} EFI_SIMPLE_TEXT_INPUT_PREFIX;

/* Compact 5x7 uppercase bitmap font (one row byte per glyph row, MSB = left). */
static const uint8_t font[128][7] = {
    ['A'] = {0x0e, 0x11, 0x11, 0x1f, 0x11, 0x11, 0x11},
    ['B'] = {0x1e, 0x11, 0x11, 0x1e, 0x11, 0x11, 0x1e},
    ['C'] = {0x0e, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0e},
    ['E'] = {0x1f, 0x10, 0x10, 0x1e, 0x10, 0x10, 0x1f},
    ['G'] = {0x0e, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0f},
    ['H'] = {0x11, 0x11, 0x11, 0x1f, 0x11, 0x11, 0x11},
    ['I'] = {0x0e, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0e},
    ['K'] = {0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11},
    ['L'] = {0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1f},
    ['M'] = {0x11, 0x1b, 0x15, 0x15, 0x11, 0x11, 0x11},
    ['N'] = {0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11},
    ['O'] = {0x0e, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0e},
    ['R'] = {0x1e, 0x11, 0x11, 0x1e, 0x14, 0x12, 0x11},
    ['S'] = {0x0f, 0x10, 0x10, 0x0e, 0x01, 0x01, 0x1e},
    ['T'] = {0x1f, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04},
    ['U'] = {0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0e},
    ['1'] = {0x04, 0x0c, 0x04, 0x04, 0x04, 0x04, 0x0e},
    ['2'] = {0x0e, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1f},
    [' '] = {0, 0, 0, 0, 0, 0, 0},
};

static void put_pixel(uint64_t base, uint32_t width, uint32_t height,
                      uint32_t pitch, uint32_t x, uint32_t y, uint32_t rgb) {
    if (x >= width || y >= height) {
        return;
    }
    volatile uint32_t *px = (volatile uint32_t *)(uintptr_t)(base + (uint64_t)y * pitch + (uint64_t)x * 4);
    *px = rgb;
}

static void draw_text(uint64_t base, uint32_t width, uint32_t height,
                      uint32_t pitch, uint32_t x, uint32_t y,
                      const char *text, uint32_t rgb) {
    uint32_t cx = x;
    for (uint64_t i = 0; text[i] != 0; i++) {
        char c = text[i];
        if (c >= 'a' && c <= 'z') {
            c = (char)(c - 'a' + 'A');
        }
        const uint8_t *glyph = ((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == ' ')
                             ? font[(unsigned char)c] : font[' '];
        for (uint32_t row = 0; row < 7; row++) {
            for (uint32_t col = 0; col < 5; col++) {
                if ((glyph[row] >> (4 - col)) & 1) {
                    for (uint32_t sy = 0; sy < 4; sy++) {
                        for (uint32_t sx = 0; sx < 4; sx++) {
                            put_pixel(base, width, height, pitch,
                                      cx + col * 4 + sx, y + row * 4 + sy, rgb);
                        }
                    }
                }
            }
        }
        cx += 6 * 4;
    }
}

EFI_STATUS EfiMain(EFI_HANDLE image_handle, EFI_SYSTEM_TABLE *system_table) {
    (void)image_handle;
    if (system_table == 0 || system_table->BootServices == 0) {
        return EFI_INVALID_PARAMETER;
    }
    void *iface = 0;
    EFI_STATUS st = system_table->BootServices->LocateProtocol(&aegis_guid_addon_api, 0, &iface);
    if (st != EFI_SUCCESS || iface == 0) {
        return EFI_NOT_FOUND;
    }
    aegis_addon_api *api = (aegis_addon_api *)iface;
    if (api->revision != 1 || api->fb_base == 0 || api->fb_bpp != 32) {
        return EFI_UNSUPPORTED;
    }
    uint64_t base = api->fb_base;
    uint32_t width = api->fb_width;
    uint32_t height = api->fb_height;
    uint32_t pitch = api->fb_pitch;

    /* Solid background + highlighted selected entry. */
    for (uint32_t y = 0; y < height; y++) {
        for (uint32_t x = 0; x < width; x++) {
            put_pixel(base, width, height, pitch, x, y, 0xff101828u);
        }
    }
    draw_text(base, width, height, pitch, 32, 32, "AEGIS MENU", 0xffe8f0ffu);
    draw_text(base, width, height, pitch, 32, 96, "1 KERNEL", 0xff30d158u);
    draw_text(base, width, height, pitch, 32, 144, "2 CHAIN", 0xff8899aau);

    uint64_t slot = 0;
    EFI_SIMPLE_TEXT_INPUT_PREFIX *con_in = (EFI_SIMPLE_TEXT_INPUT_PREFIX *)system_table->ConIn;
    void *stall = system_table->BootServices->Stall;
    if (con_in != 0 && con_in->ReadKeyStroke != 0) {
        for (uint32_t attempt = 0; attempt < 200; attempt++) {
            uint32_t key = 0;
            if (con_in->ReadKeyStroke(con_in, &key) == EFI_SUCCESS) {
                uint16_t ch = (uint16_t)(key & 0xffff);
                if (ch == '2') {
                    slot = 1;
                    draw_text(base, width, height, pitch, 32, 96, "1 KERNEL", 0xff8899aau);
                    draw_text(base, width, height, pitch, 32, 144, "2 CHAIN", 0xff30d158u);
                }
                break;
            }
            if (stall != 0) {
                ((void (*)(uint64_t))stall)(1000);
            }
        }
    }
    api->puts_ascii("MENU OK\r\n", 9);
    return api->select_payload(slot);
}
