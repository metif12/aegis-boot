# Signed addon ABI (2026-12-25)

## Authenticated path

Layer 0 stays small: no config language, shell, or parsed text UX. Optional
breadth/UX lives in signed addon PE images. The canonical 96-byte manifest
gains `manifest_flag_allow_addon` (bit 2); when set, 32 bytes immediately
after the signed command line hold the SHA-256 of `\EFI\AEGIS\ADDON.EFI`.
Because the enrolled digest covers the entire manifest file, the addon image
is pinned by the same trust anchor as the kernel and cmdline.

Before `ExitBootServices`, Layer 0:

1. reads and SHA-256-verifies the addon PE against `manifest.addon_digest`
   (fail `0x49` on mismatch);
2. installs a versioned narrow protocol (`aegis_guid_addon_api`) on its image
   handle via `InstallProtocolInterface`;
3. loads and starts the addon through firmware `LoadImage`/`StartImage`, so
   Secure Boot Authenticode verification still applies;
4. uninstalls the protocol and honors `select_payload(slot)`: slot 0 = kernel,
   slot 1 = signed chainload target (only when `manifest_flag_allow_chainload`
   is also set). Failure codes: `0x48` missing addon, `0x49` digest mismatch,
   `0x4a` firmware/addon error.

The API exposes only `revision`, `hhdm_offset`, `authenticated`, GOP
framebuffer geometry, `select_payload`, and `puts_ascii`. Addons cannot read
arbitrary files or bypass manifest policy.

## Verification

`tools/signed_addon_test.sh` builds a local PKI, signs the loader, addon
(`tests/addon.c` → `build/ADDON.EFI`), and chainload target, enrolls PK/KEK/db
into OVMF 4M Secure Boot vars, pins the addon digest in the manifest, and
asserts `SIGNED_ADDON_PASS` (`ADDON OK` + `CHAINLOAD OK`). A single-byte
tamper of the addon PE must fail with `0x49` (`SIGNED_ADDON_TAMPER_PASS`).
`src/core/manifest_test.v` covers the addon digest layout, authentication,
truncation, and single-byte tamper property.

## Graphical menu consumer

`tests/menu_addon.c` → `build/MENU.EFI` is the first UX consumer of this ABI:
it draws a 5x7 bitmap-font menu directly into the GOP framebuffer using
`aegis_addon_api` geometry, reads `'1'`/`'2'` from UEFI ConIn (default slot 0 =
kernel), and returns the choice via `select_payload`. `tools/menu_addon_test.sh`
pins its signed digest in the manifest with `flags=4` (addon only, no
chainload), boots under Secure Boot, and asserts `MENU_ADDON_PASS`
(`MENU OK` + `CMDLINE:aegis.test=1` + `FB_OK` + `REV6_OK`).
