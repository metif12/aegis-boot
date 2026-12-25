/* SPDX-License-Identifier: MIT */
ENTRY(_start)
SECTIONS
{
    . = 0xffffffff80000000;
    .multiboot_header : ALIGN(8) { KEEP(*(.multiboot_header)) }
    .text : ALIGN(4096) { *(.text .text.*) }
    .rodata : ALIGN(4096) { *(.rodata .rodata.*) }
}
