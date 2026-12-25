/* SPDX-License-Identifier: MIT
 * Minimal Multiboot2 x86_64 fixture kernel. Verifies eax/ebx/ecx/edx magic
 * and checksum, walks MBI2 tags for cmdline (1) and memory map (6), then
 * prints MB2_OK to COM1 (0x3f8). */
.section .multiboot_header,"a",@progbits
.balign 8
mb2_hdr:
    .long 0xe85250d6
    .long 4                              /* arch 4 = x86_64 */
    .long mb2_hdr_end - mb2_hdr          /* header length */
    .long -(0xe85250d6 + 4 + (mb2_hdr_end - mb2_hdr))
    .short 0                             /* end tag type */
    .short 0                             /* flags */
    .long 8                              /* size */
mb2_hdr_end:

.section .text
.global _start
_start:
    cmpl $0xe85250d6, %eax
    jne fail_magic
    cmpl $4, %ebx
    jne fail_magic
    /* eax + ebx + ecx + edx must be 0 mod 2^32 */
    movl %eax, %r8d
    addl %ebx, %r8d
    addl %ecx, %r8d
    addl %edx, %r8d
    testl %r8d, %r8d
    jnz fail_csum

    movq %rdx, %r9                       /* physical MBI2 address (identity mapped) */
    movl (%r9), %r11d                    /* total_size */
    leaq 8(%r9), %r10                    /* first tag */
    leaq 8(%r9), %r12
    addq %r11, %r12                      /* end of MBI2 */
    xorl %r13d, %r13d                    /* bit0=cmdline, bit1=mmap */

1:  cmpq %r12, %r10
    jae 2f
    movl (%r10), %eax                    /* tag type */
    movl 4(%r10), %ecx                   /* tag size */
    testl %ecx, %ecx
    jz fail_tags
    cmpl $0, %eax
    je 2f
    cmpl $1, %eax
    je .cmdline
    cmpl $6, %eax
    je .mmap
    jmp .next
.cmdline:
    orl $1, %r13d
    leaq 8(%r10), %rsi
    call serial_str
    jmp .next
.mmap:
    cmpl $24, 8(%r10)                    /* entry_size >= 24 */
    jb fail_tags
    orl $2, %r13d
.next:
    addq %rcx, %r10
    addq $7, %r10
    andq $-8, %r10
    jmp 1b

2:  cmpl $3, %r13d
    jne fail_tags
    leaq msg_ok(%rip), %rsi
    call serial_str
.Lhang:
    hlt
    jmp .Lhang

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
    jz .Lstr_done
    mov %al, %dil
    call serial_put
    jmp serial_str
.Lstr_done:
    ret

fail_magic:
    leaq msg_magic(%rip), %rsi
    call serial_str
    jmp .Lhang
fail_csum:
    leaq msg_csum(%rip), %rsi
    call serial_str
    jmp .Lhang
fail_tags:
    leaq msg_fail(%rip), %rsi
    call serial_str
    jmp .Lhang

.section .rodata
msg_ok: .asciz "MB2_OK\r\n"
msg_magic: .asciz "MB2_BADMAGIC\r\n"
msg_csum: .asciz "MB2_BADCsum\r\n"
msg_fail: .asciz "MB2_BADTAGS\r\n"
