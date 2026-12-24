# P2 results (authenticated boot, 2026-12-24)

## What is enforced

- Canonical 96-byte manifest (`AEGAMFT1`, `src/core/manifest.v`) with fixed
  fields: version, flags, total_len, min_version, entry_count, kernel_size,
  kernel SHA-256, boot_version, cmdline_len.
- SHA-256 (`src/core/sha256.v`, pure V, allocation-free) validated against NIST
  vectors (empty, "abc", 55/64/65/67-byte and multi-block inputs) and the real
  575 KB `loom.elf`.
- `tools/sign.v` generates `build/aegis.mft` + `build/enrolled_hash.v`;
  `tools/build.v --enroll` pins the manifest digest into `src/enrolled_hash.v`
  (and thus into the signed PE).
- If enrolled digest is non-zero: `SecureBoot == 1 && SetupMode == 0` required
  (unless explicitly built with `-d aegis_verified_local` for local testing),
  manifest digest must equal enrolled digest, and kernel size + SHA-256 must
  equal manifest values.
- TPM2 measurement via `EFI_TCG2_PROTOCOL.HashLogExtendEvent`: PCR 11 extended
  with `AEGIS_MANIFEST` and `AEGIS_KERNEL` digests in canonical order
  (`EV_IPL`, UAPI.5/UAPI.7). Policy flag `manifest_flag_require_tpm` fails
  closed if TCG2 is unavailable.

## Measured gate

- `v test src/core`: 6 passed, 6 total.
- `v run tools/build.v --enroll --verified-local --test`: `AEGIS AUTH` printed,
  `X64_LOOM_BOOT_PASS`, `AA64_LOADER_STARTED`.
- `tools/p2_negative_test.sh`:
  - Tampered manifest byte → `AEGIS FAIL 0x42`, no kernel boot (`P2_TAMPER_MFT_PASS`).
  - Tampered kernel byte → `AEGIS FAIL 0x44`, no kernel boot (`P2_TAMPER_KERNEL_PASS`).
- Enrolled build without Secure Boot (plain OVMF) → `AEGIS FAIL 0x40`
  (fail-closed verified).

## Bug found and fixed

The padding tail buffer in `src/core/sha256.v` was declared with 104 elements
instead of 128; two-block padding (message length ≡ 56..63 mod 64, including
575 KB `loom.elf`) wrote/read past the array, producing wrong digests. Replaced
with `[128]u8{}` and added a host cross-check against the manifest kernel hash.
This was caught by the authenticated boot gate (`AEGIS FAIL 0x44`).

## Not yet exercised

- Full UEFI Secure Boot PKI with `sbsign` + `virt-fw-vars` / swtpm; TPM
  measurement code is implemented but OVMF here has no TPM2 device (TCG2
  absent), so PCR extension is untested at runtime.
- Anti-rollback TPM NV counter, BLS boot counting, `.sbat`, `.pcrsig`.
