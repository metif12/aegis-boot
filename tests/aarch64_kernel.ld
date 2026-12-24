/* SPDX-License-Identifier: MIT */
ENTRY(_start)
SECTIONS
{
    . = 0xffffffff80000000;
    .limine_requests : ALIGN(8) { KEEP(*(.limine_requests)) }
    .text : ALIGN(4096) { *(.text .text.*) }
    .rodata : ALIGN(4096) { *(.rodata .rodata.*) }
}
