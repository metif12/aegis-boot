/* SPDX-License-Identifier: MIT
 * Minimal AArch64 Limine-protocol fixture kernel for handoff + SMP validation.
 * Prints "EK cpus: N" plus one 'A' per brought-up AP to QEMU virt PL011
 * UART (0x09000000), then waits. */
.section .limine_requests,"aw",@progbits
.balign 8
start_marker:
    .quad 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf
    .quad 0x785c6ed015d3e316, 0x181e920a7852b9d9
base_revision:
    .quad 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 2
hhdm_request:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x48dcf1cb8ad2b852, 0x63984e959a98244b
    .quad 0, 0
smp_request:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x95a67b819a1b857e, 0xa0b61b723b6a73e0
    .quad 0, 0
end_marker:
    .quad 0xadc0e0531bb10d03, 0x9572709f31764c62

.section .text
.global _start
_start:
    movz x0, #0x0900, lsl #16      // PL011 base = 0x09000000
    movz x1, #0x0045               // 'E' - entry reached
    str  w1, [x0]
    movz x1, #0x004b               // 'K'
    str  w1, [x0]
    dsb  sy

    adrp x19, smp_request
    add  x19, x19, :lo12:smp_request
    ldr  x20, [x19, #40]           // limine_smp_response*
    cbz  x20, 3f
    ldr  x21, [x20, #24]           // cpu_count
    movz x1, #0x0020               // ' '
    str  w1, [x0]
    adrp x22, msg_cpus
    add  x22, x22, :lo12:msg_cpus
2:  ldrb w1, [x22], #1
    cbz  w1, 4f
    str  w1, [x0]
    b    2b
4:  add  x1, x21, #0x30            // ASCII digit
    str  w1, [x0]
    movz x1, #0x000a               // '\n'
    str  w1, [x0]
    dsb  sy

    ldr  x22, [x20, #32]           // limine_smp_info** cpus (HHDM VA)
    mov  x23, #1                   // i = 1 (skip BSP)
5:  cmp  x23, x21
    b.hs 3f
    ldr  x24, [x22, x23, lsl #3]   // info VA
    adrp x25, ap_entry
    add  x25, x25, :lo12:ap_entry
    str  x25, [x24, #24]           // goto_address (aarch64 offset)
    dsb  ish
    add  x23, x23, #1
    b    5b
3:  wfi
    b    3b

ap_entry:
    movz x1, #0x0900, lsl #16
    movz x2, #0x0041               // 'A' - AP reached kernel
    str  w2, [x1]
    dsb  sy
6:  wfi
    b    6b

.section .rodata
msg_cpus: .asciz "cpus: "
