# P3: multi-OS chainload (2026-12-24)

## Firmware-verified chainload path

`\EFI\AEGIS\CHAIN.EFI` is loaded through `EFI_BOOT_SERVICES.LoadImage` +
`StartImage` from an in-memory buffer. Under Secure Boot, the firmware
performs Authenticode verification of the target image — Aegis contains no
PE signature parser or unverified image execution path.

Policy:
- Developer (unauthenticated) mode: chainload attempted if `CHAIN.EFI` exists.
- Authenticated mode: chainload only when `manifest_flag_allow_chainload`
  (bit 1 of the canonical manifest flags) is set by the signed manifest.
- `EFI_NOT_FOUND` falls through to the normal kernel path; any other load/start
  error fails closed (`0x50`) instead of silently ignoring a bad signed target.

Test target: `tests/chain_target.c` builds `build/CHAIN.EFI` printing
`CHAINLOAD OK`; `tools/qemu_chain_test.sh` validates the end-to-end path.
