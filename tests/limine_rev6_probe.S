/* SPDX-License-Identifier: MIT
 * x86_64 Limine rev 6 response probe kernel. Verifies that Aegis populates
 * the extended responses and the signed command line, then prints REV6_OK
 * plus the received cmdline to COM1 (0x3f8). */
.section .limine_requests,"aw",@progbits
.balign 8
start_marker:
    .quad 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf
    .quad 0x785c6ed015d3e316, 0x181e920a7852b9d9
base_revision:
    .quad 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 2
memmap_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x67cf3d9d378a806f, 0xe304acdfc50c3c62
    .quad 0, 0
hhdm_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x48dcf1cb8ad2b852, 0x63984e959a98244b
    .quad 0, 0
cmdline_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x4b161536e598651e, 0xb390ad4a2f1f303a
    .quad 0, 0
stack_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x224ef0460a8e8926, 0xe1cb0fc25f46ea3d
    .quad 0, 0
    .quad 0x20000
efi_st_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x5ceba5163eaaf6d6, 0x0a6981610cf65fcc
    .quad 0, 0
efi_memmap_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x7df62a431d6872d5, 0xa4fcdfb3e57306c8
    .quad 0, 0
kernel_file_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0xad97e90e83f1ed67, 0x31eb5d1c5ff23b69
    .quad 0, 0
boot_time_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x502746e184c088aa, 0xfbc5ec83e6327893
    .quad 0, 0
rsdp_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0xc5e77b6b397e7b43, 0x27637845accdcf3c
    .quad 0, 0
smbios_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x9e9046f11e095391, 0xaa4a520fefbde5ee
    .quad 0, 0
paging_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x95c1a0edab0944cb, 0xa4e5cb3842f7488a
    .quad 0, 0
    .quad 0, 0, 0
entry_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x13d86c035a1cd3e1, 0x2b0caa89d8f3026a
    .quad 0, 0
    .quad probe_entry
framebuffer_req:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x9d5827dcd881dd75, 0xa3148604f6fab11b
    .quad 0, 0
end_marker:
    .quad 0xadc0e0531bb10d03, 0x9572709f31764c62

.section .text
.global _start
.global probe_entry

.macro load_req name
    leaq \name\()_req(%rip), %rsi
    movq 40(%rsi), %rax
    testq %rax, %rax
    jz fail
.endm

serial_put:
    mov $0x3fd, %dx
1:  inb %dx, %al
    test $0x20, %al
    jz 1b
    mov $0x3f8, %dx
    mov %dil, %al
    outb %al, %dx
    ret

serial_str:
    lodsb
    test %al, %al
    jz 1f
    mov %al, %dil
    call serial_put
    jmp serial_str
1:  ret

_start:
probe_entry:
    leaq base_revision(%rip), %rsi
    cmpq $0, 16(%rsi)
    jne fail
    load_req memmap
    movq 8(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req hhdm
    movq 8(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req cmdline
    movq 8(%rax), %rsi
    testq %rsi, %rsi
    jz fail
    leaq msg_cmdline(%rip), %rsi
    call serial_str
    leaq cmdline_req(%rip), %rsi
    movq 40(%rsi), %rax
    movq 8(%rax), %rsi
    call serial_str
    leaq msg_newline(%rip), %rsi
    call serial_str
    load_req stack
    load_req efi_st
    movq 8(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req efi_memmap
    movq 16(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req kernel_file
    movq 8(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req boot_time
    movq 8(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req rsdp
    movq 8(%rax), %rax
    testq %rax, %rax
    jz fail
    load_req smbios
    load_req paging
    movq 8(%rax), %rax
    testq %rax, %rax
    jnz fail
    load_req framebuffer
    movq %rax, %r13
    movq 8(%r13), %rax
    testq %rax, %rax
    jz fail_fb
    movq 16(%r13), %rax
    movq (%rax), %rax
    testq %rax, %rax
    jz fail_fb
    movq 8(%rax), %rax /* limine_framebuffer.width */
    testq %rax, %rax
    jz fail_fb
    leaq msg_fb(%rip), %rsi
    call serial_str
    leaq msg_ok(%rip), %rsi
    call serial_str
1:  hlt
    jmp 1b
fail_fb:
    leaq msg_fbfail(%rip), %rsi
    call serial_str
2:  hlt
    jmp 2b
fail:
    leaq msg_fail(%rip), %rsi
    call serial_str
    jmp 2b

.section .rodata
msg_cmdline: .asciz "CMDLINE:"
msg_newline: .asciz "\r\n"
msg_fbfail: .asciz "FB_FAIL\r\n"
msg_fb: .asciz "FB_OK\r\n"
msg_ok: .asciz "REV6_OK\r\n"
msg_fail: .asciz "REV6_FAIL\r\n"
