# P3: BLS/UKI discovery (2026-12-25)

## Developer-mode discovery

`aegis_enum_dir` enumerates ASCII names from any UEFI Simple File System
volume using `EFI_FILE_INFO_ID` (bounded 512-byte record, max 64 names,
64 ASCII bytes per slot). In developer mode (`!authenticated`), Layer 0:

- scans `\EFI\Linux` for `*.efi` (case-insensitive suffix), uppercases the
  8.3 short filename, and chainloads the first image via `LoadImage`/`StartImage`
  so firmware Authenticode verification still applies when Secure Boot is on;
- scans `\loader\entries` for BLS Type #1 names and uses `core.parse_bls_counter`
  + `bls_exhausted` to skip exhausted A/B assessment entries.

Authenticated mode never parses directory entries or text config: only the
signed canonical manifest can select a payload there. This preserves the
"no config language in the authenticated path" invariant.

## Verification

`tools/qemu_uki_test.sh` places only `CHAIN.EFI` as `\EFI\Linux\test.efi`
(no hardcoded `\EFI\AEGIS\CHAIN.EFI`) and asserts `UKI_DISCOVERY_PASS`.
Note: EDK2's FAT driver is case-sensitive for mixed-case LFN directories and
uppercase 8.3 short filenames, so the directory prefix is kept verbatim while
the discovered short name is uppercased.
