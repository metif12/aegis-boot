# P1: SMP AP startup (x86_64 2026-12-24, aarch64 2026-12-25)

## Discovery

`src/core/acpi.v` provides bounded ACPI table helpers and a MADT parser that
extracts enabled Local APIC IDs from Type 0 (Local APIC) and Type 9 (Local
x2APIC) entries. `discover_aps` in `src/main.v` follows the EFI ACPI 2.0
configuration table GUID to RSDP → XSDT/RSDT → `APIC` table (MADT header is
36 bytes plus Local APIC Address and Flags, so entries begin at offset 44).

## Bringup

`src/efi/ap_trampoline.S` is hand-encoded machine code copied to physical
`0x8000` and entered via Local APIC INIT + two SIPIs (vector 8) **after**
`ExitBootServices`. It loads its own GDTR from `0x9040` (GDTR is per-CPU),
transitions real → 32-bit protected → 64-bit long mode using a flat GDT at
`0x9018`, our CR3 and `EFER.LME|NXE` (`0x900`), loads its per-AP stack and
`limine_smp_info.goto_address` pointer from low-memory slots at `0x9000`, and
parks in a `pause` loop until the kernel atomically writes `goto_address`,
zeroes all GPRs except `rdi` (HHDM `limine_smp_info*`), sets `RFLAGS=0x2`, and
jumps into the kernel AP handler. Relocating the trampoline/patch area away
from `0x6000`/`0x7000` avoids EDK2's own AP workspace; delaying AP release
until after EBS avoids EDK2 MP Services reclaiming firmware-started APs into
its HLT park loop during `ExitBootServices`.

The raw-byte encoding avoids COFF/x86_64 assembler limitations with
`.code16`/`.code32` mixed-mode code and keeps the trampoline free of runtime
relocations.

## Verification

`tools/qemu_x64_smp_test.sh` boots `loom` under QEMU with `-smp 4` and checks
`cpus: 4` plus successful boot (`pmm: free pages:`): `X64_SMP_PASS`.
`tools/qemu_x64_smp_probe_test.sh` boots a minimal Limine SMP probe kernel that
writes `goto_address` for every AP; each AP sets `extra_argument = 1` in its
`limine_smp_info`, and the BSP waits for all APs before printing `SMP_OK`:
`X64_AP_SMP_PASS`. `src/core/acpi_test.v` covers MADT parsing including
disabled CPUs, x2APIC entries, truncation, and malformed entry lengths.

Root causes fixed from adversarial review round 1 (docs/18): EDK2's
`ExitBootServices` handler reclaims MP Services APs into its own HLT loop;
`0x6000`/`0x7000` collides with EDK2's AP workspace; the trampoline omitted
`EFER.NXE` (bit 11, `0x800`), causing #PF on NX kernel `.rodata`; CR0 needed
CD/NW cleared; and the hand-encoded far jumps had to match relocated entry
offsets. aarch64 SMP is also fully verified (`AA64_SMP_PASS`).

## AArch64 (PSCI CPU_ON + MADT GICC)

`core.parse_madt_gicc` extracts enabled ARM GICC (MADT Type 11) entries, using
`arm_mpidr` at offset 72 when the entry is ACPI 6.2+ length >= 80 and falling
back to ACPI UID otherwise. `aegis_bsp_lapic_id` returns `MPIDR_EL1 & 0x0fffffff`
(Aff3..Aff0), matching the Limine aarch64 `bsp_mpidr` field. Limine aarch64
SMP responses and `limine_smp_info` have a different layout from x86_64 (40-byte
info stride, `mpidr` at +8, `goto_address` at +24, response `cpus` at +32),
selected by `$if aegis_arm64`.

`aegis_smp_start_aps_a64` starts each AP with PSCI `CPU_ON` (HVC conduit first,
then SMC fallback) using `src/efi/ap_trampoline_a64.S`: the AP enters at EL1
with MMU off, installs the BSP's VMSAv8-64 translation tables and MAIR/TCR,
enables the MMU, allocates its dedicated stack, then parks polling its physical
`limine_smp_info.goto_address` until the kernel releases it with x0 pointing at
the HHDM `limine_smp_info*`. No UEFI boot services are used after EBS.

`tests/aarch64_kernel.S` requests the Limine SMP response, prints `cpus: N`,
and has each AP print `A` after entering the kernel. `tools/qemu_aa64_kernel_test.sh`
boots QEMU virt with `-smp 4` and asserts `AA64_HANDOFF_PASS` + `AA64_SMP_PASS`.

Residual: `aegis_smp_start_aps_a64` probes PSCI_VERSION over HVC first and falls
back to SMC only on a negative status; on EL3-only firmware where HVC is
UNDEFINED (rather than returning an error), the HVC would raise a synchronous
exception before the SMC fallback runs. QEMU virt EDK2 uses the HVC conduit.
