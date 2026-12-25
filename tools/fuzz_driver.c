/* SPDX-License-Identifier: MIT
 * Deterministic ASan/UBSan fuzz driver for the V-generated core parsers.
 * Reseeds each case with one of several structured headers (manifest, ELF64,
 * ACPI MADT, Limine requests, Multiboot2, BLS counter) so mutations reach
 * deep parser loops rather than only early magic rejection. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

extern void aegis_fuzz_once(const uint8_t *buf, uint64_t len);

static uint64_t next_rand(uint64_t *state) {
    *state ^= *state << 13;
    *state ^= *state >> 7;
    *state ^= *state << 17;
    return *state;
}

static void put_u16(uint8_t *p, uint16_t v) {
    p[0] = (uint8_t)v;
    p[1] = (uint8_t)(v >> 8);
}
static void put_u32(uint8_t *p, uint32_t v) {
    for (int i = 0; i < 4; i++) p[i] = (uint8_t)(v >> (i * 8));
}
static void put_u64(uint8_t *p, uint64_t v) {
    for (int i = 0; i < 8; i++) p[i] = (uint8_t)(v >> (i * 8));
}

static void seed_structured(uint8_t *buf, uint64_t *len, uint64_t rng, int kind) {
    memset(buf, 0, 4096);
    switch (kind) {
    case 0: /* canonical 96-byte manifest + cmdline + addon digest */
        memcpy(buf, "AEGAMFT1", 8);
        buf[8] = 1;
        buf[12] = 4; /* allow_addon */
        buf[16] = 96;
        buf[24] = 1;
        buf[32] = 1;
        buf[40] = 0x34;
        buf[48] = 0xaa;
        buf[80] = 2;
        buf[88] = 8;
        memcpy(buf + 96, "cmd=abc", 7);
        for (int i = 0; i < 32; i++) buf[104 + i] = (uint8_t)(i + 1);
        *len = 136;
        break;
    case 1: /* ELF64 header + two PT_LOAD program headers */
        buf[0] = 0x7f; buf[1] = 'E'; buf[2] = 'L'; buf[3] = 'F';
        buf[4] = 2; buf[5] = 1; buf[6] = 1;
        buf[16] = 2; /* ET_EXEC */
        buf[18] = 0x3e; buf[19] = 0; /* EM_X86_64 */
        buf[20] = 1;
        put_u64(buf + 24, 0xffffffff80001000ULL); /* e_entry */
        put_u64(buf + 32, 64); put_u64(buf + 56, 64);
        put_u16(buf + 58, 56); put_u16(buf + 60, 2); put_u16(buf + 62, 64);
        put_u32(buf + 64, 1); buf[68] = 5; buf[71] = 6; put_u32(buf + 80, 0x1000);
        put_u32(buf + 88, 0); put_u64(buf + 96, 0x1000); put_u64(buf + 104, 0x1000);
        put_u32(buf + 128, 1); buf[132] = 6; buf[135] = 6; put_u64(buf + 144, 0x2000);
        put_u64(buf + 152, 0x1000); put_u64(buf + 160, 0x2000); put_u64(buf + 168, 0x1000);
        *len = 512;
        break;
    case 2: /* ACPI MADT with Type 0 and Type 11 GICC entries */
        memcpy(buf, "APIC", 4);
        buf[4] = 140; buf[8] = 3;
        buf[44] = 0; buf[45] = 8; buf[47] = 1; buf[48] = 1;
        buf[52] = 11; buf[53] = 80; buf[60] = 1;
        buf[124] = 2; /* arm_mpidr low byte */
        *len = 140;
        break;
    case 3: /* Limine start marker + base revision + common magic requests */
        buf[0] = 0xae; buf[1] = 0xe7; buf[2] = 0xd1; buf[3] = 0xf6;
        buf[4] = 0xf6; buf[5] = 0xb8; buf[6] = 0xf4; buf[7] = 0xb3;
        buf[8] = 0xcf; buf[9] = 0xfc; buf[10] = 0x40; buf[11] = 0x69;
        buf[12] = 0x1a; buf[13] = 0xb9; buf[14] = 0xfa; buf[15] = 0xfa;
        buf[32] = 0xc8; buf[35] = 0xf9; buf[39] = 0x56; buf[43] = 0xdc;
        buf[48] = 0xc7; buf[55] = 0xb1; buf[56] = 0xdd; buf[63] = 0x30;
        buf[64] = 0x0a; buf[71] = 0x82; buf[72] = 0xe8; buf[79] = 0x7b;
        buf[80] = 0x67; buf[87] = 0xcf; buf[88] = 0x3d; buf[95] = 0x9d;
        buf[96] = 0xe3; buf[103] = 0x04; buf[104] = 0xac; buf[111] = 0xdf;
        buf[112] = 0xc5; buf[119] = 0x77; buf[120] = 0xb6; buf[127] = 0x43;
        buf[128] = 0xad; buf[129] = 0xc0; buf[130] = 0xe0; buf[131] = 0x53;
        *len = 160;
        break;
    case 4: /* Multiboot2 header with valid checksum */
        buf[0] = 0xd6; buf[1] = 0x50; buf[2] = 0x52; buf[3] = 0xe8;
        buf[4] = 4; buf[8] = 16;
        buf[12] = (uint8_t)(0u - (0xe85250d6u + 4u + 16u));
        buf[13] = (uint8_t)((0u - (0xe85250d6u + 4u + 16u)) >> 8);
        buf[14] = (uint8_t)((0u - (0xe85250d6u + 4u + 16u)) >> 16);
        buf[15] = (uint8_t)((0u - (0xe85250d6u + 4u + 16u)) >> 24);
        *len = 64;
        break;
    default: /* BLS Type #1 config + boot-counting filename */
        memcpy(buf, "title Aegis\r\nlinux aegis.elf\r\ninitrd initrd.img\r\noptions quiet\r\n", 64);
        *len = 64;
        break;
    }
}

int main(void) {
    static uint8_t buf[4096];
    uint64_t rng = 0x9e3779b97f4a7c15ULL;
    for (int case_i = 0; case_i < 6000; case_i++) {
        uint64_t len = 0;
        seed_structured(buf, &len, next_rand(&rng), case_i % 6);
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
