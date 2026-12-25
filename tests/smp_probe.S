/* SPDX-License-Identifier: MIT
 * x86_64 Limine SMP AP wake probe. Each AP sets extra_argument = 1 in its
 * limine_smp_info (offset 24); the BSP waits for all APs and prints SMP_OK
 * (or SMP_FAIL) on COM1. No AP serial output, so there is no interleaving. */
.section .limine_requests,"aw",@progbits
.balign 8
start_marker:
    .quad 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf
    .quad 0x785c6ed015d3e316, 0x181e920a7852b9d9
base_revision:
    .quad 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 2
smp_request:
    .quad 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    .quad 0x95a67b819a1b857e, 0xa0b61b723b6a73e0
    .quad 0, 0
end_marker:
    .quad 0xadc0e0531bb10d03, 0x9572709f31764c62

.section .text
.global _start
_start:
    leaq smp_request(%rip), %rbx
    movq 40(%rbx), %rax
    testq %rax, %rax
    jz fail
    movl 16(%rax), %r12d          /* cpu_count */
    movq 24(%rax), %r13           /* cpus pointer array */
    cmpl $2, %r12d
    jb fail
    movl $1, %r14d                 /* index 0 is the BSP */
1:  cmpq %r12, %r14
    jae 2f
    movq (%r13,%r14,8), %rdi
    cmpl $0, (%rdi)
    je 3f
    leaq ap_entry(%rip), %rax
    movq %rax, 16(%rdi)           /* goto_address */
3:  incq %r14
    jmp 1b
2:  movl $1, %r14d
    movq $20000000, %r15
4:  cmpq %r12, %r14
    jae 5f
    movq (%r13,%r14,8), %rdi
    cmpq $1, 24(%rdi)             /* extra_argument set by AP */
    jne 6f
    incq %r14
    jmp 4b
6:  pause
    decq %r15
    jnz 4b
    leaq msg_fail(%rip), %rsi
    call serial_str
    movq %r14, %rdi
    addq $'0', %rdi
    call serial_put
    jmp .Lhang
5:  leaq msg_ok(%rip), %rsi
    call serial_str
.Lhang:
    hlt
    jmp .Lhang

ap_entry:
    movq $1, 24(%rdi)             /* limine_smp_info.extra_argument */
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

fail:
    leaq msg_fail(%rip), %rsi
    call serial_str
    jmp .Lhang

.section .rodata
msg_ok: .asciz "SMP_OK\r\n"
msg_fail: .asciz "SMP_FAIL\r\n"
