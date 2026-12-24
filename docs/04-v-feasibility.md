# V and toolchain feasibility

## Verified host facts (2026-12-24)

- V: `V 0.5.3 af62212` at `C:\Users\MR\v-0.5.2-release\v.exe` (matches Loom's
  pinned V version).
- Windows: `git`, `qemu-system-x86_64`, `python3`, `wsl` available; `clang`,
  `lld-link`, `llvm-objcopy` are **not** on Windows PATH.
- WSL (Ubuntu): `clang 18.1.3`, `ld.lld`, `lld-link`, `llvm-objcopy`, `gcc`,
  `make`, `qemu-system-x86_64`, `python3`, `git` — full LLVM/UEFI cross-build
  toolchain present.
- GitHub CLI: authenticated as `metif12` with `repo` scope.
- `vlib/crypto` in V provides `sha256`, `sha512`, `sha3`, `blake2b`, `blake2s`,
  `blake3`, `ed25519`, `ecdsa`, `x509`, `pem`, `hmac`, `hkdf`, `rand`, `subtle`.

## Proven V-to-freestanding pipeline

Working examples in this workspace:

1. `vinix/apple-boot/compile-v.py` — a **bootloader written in V** for Apple
   Silicon (iBoot → Limine handoff), compiled with:

   ```
   v -shared -no-builtin -no-closures -os vinix -target-libc-headers \
     -nofloat -gc none -manualfree -o <out>.c <sources>
   ```

   then compiled with Clang/lld via `apple-boot.ld`. The V module exports its
   entry via `@[export: 'limine_answer']`, uses `__global` / `@[cinit]` for
   fixed globals, and supplies `memcpy`/`memmove`/`memset`/`memcmp`/`strlen`/
   `strcmp` itself with `@[export: '...']`. The generated C needs no hosted
   printf macros when `-no-builtin` is used; `#include <inttypes.h>` is removed
   and `<stdint.h>` supplied by the freestanding header tree.

2. `loom/README.md` — V freestanding kernel build:

   ```
   v -cc gcc -os vinix -gc none -nofloat -d no_backtrace \
     -cflags -nostdlib -cflags -ffreestanding ...
   ```

   Important host constraint recorded there: V on Windows rejects
   `-freestanding` for a Windows target ("no vlib/builtin/windows_bare runtime
   exists"), so freestanding builds were verified in WSL.

3. `vlib/v/help/build/build-c.txt` documents:
   - `-freestanding`: no libc, Linux targets only, needs `-bare-builtin-dir`;
   - `-target-libc-headers`: target supplies its own C library headers,
     compiles with `-nostdinc -ffreestanding` (kernel case, distinct from
     `-freestanding`);
   - `-no-preludes`, `-custom-prelude`, `-no-builtin`, `-no-closures`,
     `-nofloat`, `-gc none`, `-manualfree`, `-is_o`, `-shared`, `-os cross`,
     `-target`, `-cflags`, `-ldflags`.

## Chosen P0 pipeline for UEFI

```
src/*.v  ──(V: -os vinix -target-libc-headers -shared -no-builtin
              -no-closures -nofloat -gc none -manualfree -d no_backtrace)
          └──> build/aegis.c
                 ├── clang -target x86_64-unknown-uefi -ffreestanding ... -c
                 │    + src/efi/entry.c ──> lld-link /subsystem:efi_application
                 │                          /entry:EfiMain ──> BOOTX64.EFI
                 └── clang -target aarch64-unknown-uefi -ffreestanding ... -c
                      + src/efi/entry.c ──> lld-link /subsystem:efi_application
                                            /entry:EfiMain ──> BOOTAA64.EFI
```

The entry shim (`src/efi/entry.c`) provides `EfiMain`, zeroes `.bss`, supplies
the small libc subset V's generated C expects, and calls the exported V entry
`aegis_main(image_handle, system_table)`.

## Known unknowns to validate in P0

- Exact V flags that produce clean freestanding C on the Windows V host vs WSL.
- Whether V globals/`@[cinit]` initialisation runs under `-no-builtin` in a PE
  image (the `apple-boot` linker script discards `.init_array`; Aegis must
  explicitly init any V runtime state if needed).
- Symbol set V's generated C actually requires (`memcpy`, `memset`, `memmove`,
  `memcmp`, `strlen`, plus any V panic/builtin hooks).
- PE relocation/subsystem flags accepted by OVMF for both architectures.
- Availability of an aarch64 OVMF image locally for QEMU boot testing.
