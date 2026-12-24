# P1: x86_64 SMP AP startup (2026-12-24)

## Discovery

`src/core/acpi.v` provides bounded ACPI table helpers and a MADT parser that
extracts enabled Local APIC IDs from Type 0 (Local APIC) and Type 9 (Local
x2APIC) entries. `discover_aps` in `src/main.v` follows the EFI ACPI 2.0
configuration table GUID to RSDP → XSDT/RSDT → `APIC` table (MADT header is
36 bytes plus Local APIC Address and Flags, so entries begin at offset 44).

## Bringup

`src/efi/ap_trampoline.S` is hand-encoded machine code (175 bytes) copied to
physical `0x7000` and entered via Local APIC INIT + two SIPIs (vector 7). It
transitions real → 32-bit protected → 64-bit long mode using a flat GDT at
`0x6018` and the BSP's CR3, loads its per-AP stack from the `0x6000` patch
page, and parks in a `pause` loop polling the HHDM pointer to its
`limine_smp_info.goto_address`. The kernel releases each AP by atomically
writing that field, per Limine base rev 2.

The raw-byte encoding avoids COFF/x86_64 assembler limitations with
`.code16`/`.code32` mixed-mode code and keeps the trampoline free of runtime
relocations.

## Verification

`tools/qemu_x64_smp_test.sh` boots `loom` under QEMU with `-smp 4` and checks
`cpus: 4` plus successful boot (`pmm: free pages:`). Result: `X64_SMP_PASS`.
`src/core/acpi_test.v` covers MADT parsing including disabled CPUs, x2APIC
entries, truncation, and malformed entry lengths.

Residual: aarch64 SMP AP startup via PSCI/MADT remains unimplemented.
