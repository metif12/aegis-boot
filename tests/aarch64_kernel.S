/* SPDX-License-Identifier: MIT
 * Minimal AArch64 Limine-protocol fixture kernel for handoff validation.
 * Prints 'K' to QEMU virt PL011 UART (0x09000000), then waits. */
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
end_marker:
    .quad 0xadc0e0531bb10d03, 0x9572709f31764c62

.section .text
.global _start
_start:
    movz x0, #0x0900, lsl #16      // PL011 base = 0x09000000
    movz x1, #0x0045               // 'E' - entry reached
    str  w1, [x0]
    dsb  sy
    movz x1, #0x004b               // 'K'
    str  w1, [x0]
    dsb  sy
1:  wfi
    b    1b
