/* SPDX-License-Identifier: MIT
 * x86_64 SMP AP trampoline, hand-encoded machine code because the COFF x86_64
 * assembler does not honor .code16/.code32 for mixed-mode startup. Copied to
 * physical 0x7000 and entered via INIT/SIPI with CS=0x0700, IP=0.
 *
 * Fixed low-memory layout (written by aegis_smp_start_aps):
 *   0x6000: cr3 (u64)
 *   0x6008: this AP's stack top (u64)
 *   0x6010: HHDM address of this AP's limine_smp_info.goto_address (u64)
 *   0x6018: GDT (5 descriptors, 40 bytes)
 *   0x6040: GDTR (6 bytes: limit=0x27, base=0x6018)
 *   0x6060: HHDM limine_smp_info* passed in rdi on kernel entry (u64)
 */
.text
.global _aegis_ap_trampoline_start
.global _aegis_ap_trampoline_end

_aegis_ap_trampoline_start:
/* --- 16-bit real mode @ 0x7000 ---------------------------------------- */
.byte 0xfa                                 /* cli                        */
.byte 0x31, 0xc0                           /* xor ax, ax                 */
.byte 0x8e, 0xd8                           /* mov ds, ax                 */
.byte 0x8e, 0xc0                           /* mov es, ax                 */
.byte 0x8e, 0xd0                           /* mov ss, ax                 */
.byte 0xbc, 0x00, 0x60                     /* mov sp, 0x6000             */
.byte 0x0f, 0x01, 0x16, 0x40, 0x60         /* lgdt [0x6040] (per-AP GDTR) */
.byte 0x66, 0x0f, 0x20, 0xc0               /* mov eax, cr0               */
.byte 0x66, 0x83, 0xc8, 0x01               /* or eax, 1 (PE)             */
.byte 0x66, 0x0f, 0x22, 0xc0               /* mov cr0, eax               */
.byte 0x66, 0xea, 0x26, 0x70, 0x00, 0x00, 0x08, 0x00 /* ljmp 0x08:0x7026 */

/* --- 32-bit protected mode @ 0x7026 ----------------------------------- */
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
.byte 0x0d, 0x00, 0x01, 0x00, 0x00         /* or eax, 0x100 (LME)        */
.byte 0x0f, 0x30                           /* wrmsr                      */
.byte 0xb9, 0x80, 0x00, 0x00, 0xc0         /* mov ecx, 0xc0000080        */
.byte 0x0f, 0x32                           /* rdmsr                      */
.byte 0x0d, 0x00, 0x02, 0x00, 0x00         /* or eax, 0x200 (NXE)        */
.byte 0x0f, 0x30                           /* wrmsr                      */
.byte 0xa1, 0x00, 0x60, 0x00, 0x00         /* mov eax, [0x6000] (cr3)    */
.byte 0x0f, 0x22, 0xd8                     /* mov cr3, eax               */
.byte 0x0f, 0x20, 0xc0                     /* mov eax, cr0               */
.byte 0x0d, 0x00, 0x00, 0x01, 0x80         /* or eax, 0x80010000 (WP|PG) */
.byte 0x0f, 0x22, 0xc0                     /* mov cr0, eax               */
.byte 0xea, 0x72, 0x70, 0x00, 0x00, 0x18, 0x00 /* ljmp 0x18:0x7072        */

/* --- 64-bit long mode @ 0x7072 ---------------------------------------- */
.byte 0x48, 0xb8, 0x08, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 /* movabs rax, 0x6008 */
.byte 0x48, 0x8b, 0x20                     /* mov rsp, [rax]             */
.byte 0x48, 0x83, 0xe4, 0xf0               /* and rsp, -16               */
.byte 0x66, 0xb8, 0x20, 0x00               /* mov ax, 0x20               */
.byte 0x8e, 0xd0                           /* mov ss, ax                 */
.byte 0x8e, 0xd8                           /* mov ds, ax                 */
.byte 0x8e, 0xc0                           /* mov es, ax                 */
.byte 0x8e, 0xe0                           /* mov fs, ax                 */
.byte 0x8e, 0xe8                           /* mov gs, ax                 */
.byte 0x48, 0xb8, 0x10, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 /* movabs rax, 0x6010 */
.byte 0x4c, 0x8b, 0x20                     /* mov r12, [rax] (goto ptr)  */
.byte 0x48, 0xb8, 0x60, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 /* movabs rax, 0x6060 */
.byte 0x48, 0x8b, 0x38                     /* mov rdi, [rax] (smp_info*) */
.byte 0xf3, 0x90                           /* ap_park: pause             */
.byte 0x49, 0x8b, 0x04, 0x24               /* mov rax, [r12]             */
.byte 0x48, 0x85, 0xc0                     /* test rax, rax              */
.byte 0x74, 0xf5                           /* je ap_park                 */
.byte 0xff, 0xe0                           /* jmp rax (rdi=smp_info*)    */
_aegis_ap_trampoline_end:
