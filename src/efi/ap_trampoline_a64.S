/* SPDX-License-Identifier: MIT
 * AArch64 SMP AP trampoline started by PSCI CPU_ON at EL1 with MMU off.
 * x0 on entry is the physical address of this AP's 64-byte context:
 *   +0  ttbr0_el1/ttbr1_el1 physical (level-0 table)
 *   +8  tcr_el1
 *   +16 mair_el1
 *   +24 sctlr_el1 bits to set
 *   +32 sctlr_el1 bits to clear (WXN)
 *   +40 physical address of limine_smp_info.goto_address
 *   +48 HHDM virtual address of limine_smp_info
 *   +56 dedicated AP stack top (physical, identity-mapped)
 */
.text
.balign 64
.global aegis_a64_ap_entry
aegis_a64_ap_entry:
    ic iallu
    dsb sy
    isb
    mov x19, x0                 /* x19 = context physical address */

    ldr x0, [x19, #0]           /* root */
    ldr x1, [x19, #8]           /* tcr */
    ldr x2, [x19, #16]          /* mair */
    ldr x3, [x19, #24]          /* sctlr bits */
    ldr x4, [x19, #32]          /* sctlr clear */
    ldr x5, [x19, #56]          /* stack top */

    msr mair_el1, x2
    msr tcr_el1, x1
    msr ttbr0_el1, x0
    msr ttbr1_el1, x0
    mov x2, #0
    msr cpacr_el1, x2           /* disable FP/SIMD (Limine handoff state) */
    msr daifset, #0xf           /* mask all interrupts */
    dsb ishst
    tlbi vmalle1is
    dsb ish
    isb
    mrs x2, sctlr_el1
    bic x2, x2, x4
    orr x2, x2, x3
    msr sctlr_el1, x2           /* enable MMU, caches, alignment check */
    isb
    mov sp, x5

    ldr x20, [x19, #40]         /* physical goto_address pointer */
1:  ldr x21, [x20]              /* kernel sets goto_address after ExitBootServices */
    cbz x21, 1b
    dsb ish
    isb
    ldr x0, [x19, #48]          /* x0 = HHDM limine_smp_info* */
    mov x16, x21                /* kernel AP entry */

    mov x1, #0                  /* zero all other GPRs for a clean handoff */
    mov x2, #0
    mov x3, #0
    mov x4, #0
    mov x5, #0
    mov x6, #0
    mov x7, #0
    mov x8, #0
    mov x9, #0
    mov x10, #0
    mov x11, #0
    mov x12, #0
    mov x13, #0
    mov x14, #0
    mov x15, #0
    mov x17, #0
    mov x18, #0
    mov x19, #0
    mov x20, #0
    mov x21, #0
    mov x22, #0
    mov x23, #0
    mov x24, #0
    mov x25, #0
    mov x26, #0
    mov x27, #0
    mov x28, #0
    mov x29, #0
    mov x30, #0
    br x16
