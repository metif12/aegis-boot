# Developer-mode Multiboot2 handoff (2026-12-25)

## Scope

Authenticated mode never parses an alternate boot protocol: the signed
manifest selects either the pinned ELF kernel or a firmware-verified chainload
target. In developer mode (`!authenticated`), x86_64 Layer 0 additionally
checks for `\mb2.elf` and verifies a Multiboot2 header in its first 32 KiB
(`core.has_mb2_header`: magic `0xe85250d6`, arch 0/4, length, and 32-bit
checksum). A valid header selects the Multiboot2 handoff; otherwise the normal
Limine ELF path runs.

## MBI2 construction

`src/core/mb2.v` provides bounded header/tag/LE helpers and `build_mb2_info`
in `src/main.v` emits the Multiboot2 information structure in 32 KiB of
bootloader-reclaimable pages pre-allocated before `ExitBootServices`:

- tag 1 (cmdline): NUL-terminated empty string in developer mode
- tag 2 (bootloader name): `"Aegis"`
- tag 6 (memory map): 24-byte entries built from the final Limine memory map
  (usable→1, ACPI reclaimable→2, ACPI NVS→3, bad→4, other→5)
- tag 0 (end)

`aegis_enter_mb2` loads our CR3, flat GDT, and dedicated stack, sets
`eax=0xe85250d6`, `ebx=4`, `ecx=-(eax+ebx+edx)`, `edx=mbi_phys`, zeroes all
other GPRs, masks interrupts (`RFLAGS=0x2`), and jumps into the kernel in
64-bit long mode with identity + HHDM mappings active.

## Verification

`tools/qemu_mb2_test.sh` boots `tests/mb2_kernel.S` (linked by
`tests/mb2_kernel.ld`), which verifies the magic/checksum and walks MBI2 tags
for cmdline and memory map before printing `MB2_OK`. `src/core/mb2_test.v`
covers header checksum validation and tag encoding. Result: `MB2_HANDOFF_PASS`.

`tools/qemu_mb2_test.sh` also places a BLS Type #1 config at
`\loader\entries\aegis.conf` with `options aegis.bls=1`; developer-mode Layer 0
parses it with `core.parse_bls_config` and passes those options as the Multiboot2
command-line tag. Raw Linux bzImage/initrd handoff remains unimplemented (only
Aegis-supported payloads are booted from BLS configs).
