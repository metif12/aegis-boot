/* SPDX-License-Identifier: MIT
 * x86_64 SMP AP trampoline, hand-encoded machine code because the COFF x86_64
 * assembler does not honor .code16/.code32 for mixed-mode startup. Copied to
 * physical 0x8000 and entered via INIT/SIPI vector 8 (CS=0x0800, IP=0).
 *
 * Fixed low-memory layout (written by aegis_smp_wake_aps):
 *   0x9000: cr3 (u64)
 *   0x9008: this AP's stack top (u64)
 *   0x9010: HHDM address of this AP's limine_smp_info.goto_address (u64)
 *   0x9018: GDT (5 descriptors, 40 bytes)
 *   0x9040: GDTR (6 bytes: limit=0x27, base=0x9018)
 *   0x9060: HHDM limine_smp_info* passed in rdi on kernel entry (u64)
 */
.text
.global _aegis_ap_trampoline_start
.global _aegis_ap_trampoline_end

_aegis_ap_trampoline_start:
/* --- 16-bit real mode @ 0x8000 ---------------------------------------- */
.byte 0xfa                                 /* cli                        */
.byte 0x31, 0xc0                           /* xor ax, ax                 */
.byte 0x8e, 0xd8                           /* mov ds, ax                 */
.byte 0x8e, 0xc0                           /* mov es, ax                 */
.byte 0x8e, 0xd0                           /* mov ss, ax                 */
.byte 0xbc, 0x00, 0x90                     /* mov sp, 0x9000             */
.byte 0x0f, 0x01, 0x16, 0x40, 0x90         /* lgdt [0x9040] (per-AP GDTR) */
.byte 0x66, 0x0f, 0x20, 0xc0               /* mov eax, cr0               */
.byte 0x66, 0x83, 0xc8, 0x01               /* or ax, 1 (PE)              */
.byte 0x66, 0x0f, 0x22, 0xc0               /* mov cr0, eax               */
.byte 0x66, 0xea, 0x25, 0x80, 0x00, 0x00, 0x08, 0x00 /* ljmp 0x08:0x8025 */

/* --- 32-bit protected mode @ 0x8025 ----------------------------------- */
.byte 0x66, 0xb8, 0x10, 0x00               /* mov ax, 0x10               */
.byte 0x8e, 0xd8                           /* mov ds, ax                 */
.byte 0x8e, 0xc0                           /* mov es, ax                 */
.byte 0x8e, 0xd0                           /* mov ss, ax                 */
.byte 0x8e, 0xe0                           /* mov fs, ax                 */
.byte 0x8e, 0xe8                           /* mov gs, ax                 */
.byte 0x0f, 0x20, 0xe0                     /* mov eax, cr4               */
.byte 0x83, 0xc8, 0x20                     /* or eax, 0x20 (PAE)         */
.byte 0x0f, 0x22, 0xe0                     /* mov cr4, eax               */
.byte 0xb9, 0x80, 0x00, 0x00, 0xc0         /* mov ecx, 0xc0000080        */
.byte 0x0f, 0x32                           /* rdmsr                      */
.byte 0x0d, 0x00, 0x09, 0x00, 0x00         /* or eax, 0x900 (LME|NXE)    */
.byte 0x0f, 0x30                           /* wrmsr                      */
.byte 0xa1, 0x00, 0x90, 0x00, 0x00         /* mov eax, [0x9000] (cr3)    */
.byte 0x0f, 0x22, 0xd8                     /* mov cr3, eax               */
.byte 0x0f, 0x20, 0xc0                     /* mov eax, cr0               */
.byte 0x25, 0xff, 0xff, 0xff, 0x1f         /* and eax, 0x1fffffff (no CD/NW) */
.byte 0x0d, 0x00, 0x00, 0x01, 0x80         /* or eax, 0x80010000 (WP|PG) */
.byte 0x0f, 0x22, 0xc0                     /* mov cr0, eax               */
.byte 0xea, 0x69, 0x80, 0x00, 0x00, 0x18, 0x00 /* ljmp 0x18:0x8069        */

/* --- 64-bit long mode @ 0x8069 ---------------------------------------- */
.byte 0x48, 0xb8, 0x08, 0x90, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 /* movabs rax, 0x9008 */
.byte 0x48, 0x8b, 0x20                     /* mov rsp, [rax]             */
.byte 0x48, 0x83, 0xe4, 0xf0               /* and rsp, -16               */
.byte 0x66, 0xb8, 0x20, 0x00               /* mov ax, 0x20               */
.byte 0x8e, 0xd0                           /* mov ss, ax                 */
.byte 0x8e, 0xd8                           /* mov ds, ax                 */
.byte 0x8e, 0xc0                           /* mov es, ax                 */
.byte 0x8e, 0xe0                           /* mov fs, ax                 */
.byte 0x8e, 0xe8                           /* mov gs, ax                 */
.byte 0x48, 0xb8, 0x10, 0x90, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 /* movabs rax, 0x9010 */
.byte 0x4c, 0x8b, 0x20                     /* mov r12, [rax] (goto ptr)  */
.byte 0x48, 0xb8, 0x60, 0x90, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 /* movabs rax, 0x9060 */
.byte 0x48, 0x8b, 0x38                     /* mov rdi, [rax] (smp_info*) */
.byte 0xf3, 0x90                           /* ap_park: pause             */
.byte 0x49, 0x8b, 0x04, 0x24               /* mov rax, [r12]             */
.byte 0x48, 0x85, 0xc0                     /* test rax, rax              */
.byte 0x74, 0xf5                           /* je ap_park                 */
/* Limine AP entry: all GPRs zero except rdi (smp_info*), RFLAGS=0x2. */
.byte 0x31, 0xdb                           /* xor ebx, ebx               */
.byte 0x31, 0xc9                           /* xor ecx, ecx               */
.byte 0x31, 0xd2                           /* xor edx, edx               */
.byte 0x31, 0xf6                           /* xor esi, esi               */
.byte 0x45, 0x31, 0xc0                     /* xor r8d, r8d               */
.byte 0x45, 0x31, 0xc9                     /* xor r9d, r9d               */
.byte 0x45, 0x31, 0xd2                     /* xor r10d, r10d             */
.byte 0x45, 0x31, 0xdb                     /* xor r11d, r11d             */
.byte 0x45, 0x31, 0xe4                     /* xor r12d, r12d             */
.byte 0x45, 0x31, 0xed                     /* xor r13d, r13d             */
.byte 0x45, 0x31, 0xf6                     /* xor r14d, r14d             */
.byte 0x45, 0x31, 0xff                     /* xor r15d, r15d             */
.byte 0x48, 0x31, 0xed                     /* xor rbp, rbp               */
.byte 0x6a, 0x02, 0x9d                     /* push $2; popfq             */
.byte 0xff, 0xe0                           /* jmp rax (rdi=smp_info*)    */
_aegis_ap_trampoline_end:
