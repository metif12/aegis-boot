# P0 measurements and evidence (2026-12-24)

## Toolchain facts discovered

- Ubuntu clang 18.1.3's `-target x86_64-unknown-uefi` and
  `-target aarch64-unknown-uefi` fail on this host with:
  `backend data layout 'e-m:w-...' does not match expected target description
  'e-m:e-...'` (even for a 1-line C file).
- **Working alternative:** clang `-target x86_64-pc-windows-msvc` and
  `-target aarch64-pc-windows-msvc` (the ABI UEFI specifies on both
  architectures), linked with `lld-link /subsystem:efi_application
  /entry:EfiMain /opt:ref`. This produces valid PE/COFF EFI applications
  (Subsystem = `IMAGE_SUBSYSTEM_EFI_APPLICATION` on both).
- V codegen works from the Windows host with:
  `-shared -no-builtin -no-closures -os vinix -target-libc-headers -nofloat
  -gc none -manualfree -o build/aegis.c src` (proven pattern from
  `vinix/apple-boot/compile-v.py`).
- Because `-no-builtin` removes V builtin string properties, P0 passes a
  fixed `const [13]u8` byte array to the C console shim rather than a V string.
- V's generated C includes `<inttypes.h>` unconditionally; clang's UEFI
  resource copy uses `#include_next <inttypes.h>` into a hosted libc. Supplying
  minimal `src/efi/include/{inttypes.h,stdio.h}` shims with `-nostdlibinc
  -isystem src/efi/include` resolves this without modifying generated C.

## P0 boot results

| Target | Image | Size | Result |
|---|---|---|---|
| x86_64 | `build/BOOTX64.EFI` | 3072 bytes | QEMU q35 + OVMF prints `AEGIS P0 OK`, `X64_BOOT_PASS` |
| aarch64 | `build/BOOTAA64.EFI` | 3072 bytes | QEMU virt + EDK2 prints `AEGIS P0 OK`, `AA64_BOOT_PASS` |

Both images contain no Boehm GC, malloc, or hosted stdio symbols after
`/opt:ref`; PE subsystem verified as EFI application.

## Final P0 gate (`v run tools/build.v --test`, 2026-12-24)

- V codegen: `-shared -no-builtin -no-closures -os vinix -target-libc-headers
  -nofloat -gc none -manualfree` → `build/aegis.c`, with `src/core/bits.v`
  compiled into the UEFI image as a second V module.
- `v test src/core`: 1 passed, 1 total.
- `build/BOOTX64.EFI`: `b39453beadacfddc2b912d3fd725cf529e1e3ca77460ab7465f930c0c850a453`
- `build/BOOTAA64.EFI`: `66261b081a7c82ae349059774f763450e6157c20ed0f2ef1fd6298a79a7c6e2f`
- `X64_BOOT_PASS`, `AA64_BOOT_PASS`, `aegis: P0 boot tests passed`.

## Bug caught by boot test

The first aarch64/x86_64 boot printed only `A`: the C console shim wrote one
`CHAR16` plus an extra NUL per ASCII byte (`line[i*2]`), so UEFI's
NUL-terminated UCS-2 string terminated after the first character. Fixed to one
`CHAR16` per ASCII byte (`line[j++] = (CHAR16)c`). This is the first concrete
validation of the "compile + actually boot" gate.
