# Limine rev 6 responses, signed cmdline, and AArch64 handoff progress (2026-12-24)

## Authenticated command line

The canonical manifest stays 96 bytes of fixed header, while `\BOOT\AEGIS.MFT`
may carry `cmdline_len` trailing bytes (NUL-terminated ASCII, <= 4096 bytes).
`core.parse_manifest` requires `len == 96 + cmdline_len` and computes the
SHA-256 digest over the **entire file** (header + cmdline). The enrolled digest
pinned in the signed PE therefore authenticates the exact kernel command line.
`tools/sign.v --cmdline TEXT` generates such a manifest.

## Extended Limine responses

Added request IDs and spec-conformant responses for: `cmdline`,
`efi_system_table`, `efi_memmap`, `kernel_file`, `stack_size`, `entry_point`,
`boot_time` (via `RuntimeServices.GetTime`), `rsdp`, `smbios`, and
`paging_mode` (4-level). Base revision tags are acknowledged only for revisions
<= 2, so a kernel requesting a newer revision detects the mismatch.

Handoff now allocates a dedicated bootloader-reclaimable stack (64 KiB default,
configurable via `LIMINE_STACK_SIZE_REQUEST` up to 1 MiB), switches RSP/SP, and
zeroes all general-purpose registers before entering the kernel; x86_64 pushes
an invalid return address of 0. The `entry_point` request can override the ELF
entry address within the loaded kernel's virtual range.

`tests/limine_rev6_probe.S` + `tools/qemu_limine_rev6_test.sh` boot a signed
probe kernel with `--cmdline "aegis.test=1"` and assert `CMDLINE:aegis.test=1`
and `REV6_OK` over COM1 (`LIMINE_REV6_PASS`).

## AArch64 handoff

Dual-architecture V codegen emits `build/aegis_x64.c` and
`build/aegis_aa64.c` (`-d aegis_arm64` for the latter). `a64_map_2m` /
`a64_map_4k` build VMSAv8-64 4 KiB / 2 MiB descriptors with MAIR Attr0 (Normal
WB) and Attr1 (Device-nGnRnE), T0SZ/T1SZ=16 (48-bit VA), and CPACR/DAIF/SCTLR
setup in `aegis_enter_kernel_a64`. EFI MMIO and MMIO-port descriptors are mapped
as Device-nGnRnE in both the identity and HHDM windows so UART access is not
cached. `aegis_fail` also writes directly to PL011 on aarch64, because EDK2
tears down ConOut at `ExitBootServices`.

Status: `AEGIS HANDOFF` is reached in authenticated mode under QEMU virt;
`AA64_HANDOFF_PASS` (`E` + `K` from the PL011 fixture kernel) is still pending
verification once host commit charge allows QEMU's 1 GiB TCG JIT allocation.
