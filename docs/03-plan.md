# Roadmap and exit gates

Every phase must pass the same gate before the next begins:
1. **Compiles** for real (V → C → clang/lld for both UEFI targets where applicable).
2. **Runs** for real (QEMU/OVMF, not just a successful link).
3. **Tested** (host parser tests + integration suite; skipped coverage named).
4. **Formatted** (`v fmt -w` on touched `.v`, `v fmt -l` clean).
5. **Reviewed** (full diff read before pushing).

## P0 — V → UEFI PE spike (complete, 2026-12-24)

Deliverables:
- `src/main.v`: V entry point that reaches `EfiMain`, writes to UEFI console,
  and calls the shared checked-reader core module (`src/core/bits.v`).
- `src/core/bits.v` + `bits_test.v`: bounded LE readers and manifest header
  parser, tested natively with `v test src/core`.
- `src/efi/entry.c` + `src/efi/efi.h`: freestanding C/PE entry shim calling V.
- `tools/build.v`: V build driver invoking V codegen + WSL clang/lld + QEMU
  boot tests (`v run tools/build.v --test`).
- `Makefile`: WSL entry point (`make`, `make test`, `make clean`).
- `tools/llvm_build.sh`, `tools/qemu_x64.sh`, `tools/qemu_aa64.sh`.

Exit criteria (all met; see [06-p0-results.md](06-p0-results.md)):
- `BOOTX64.EFI` and `BOOTAA64.EFI` produced (3072 bytes each), PE subsystem
  `IMAGE_SUBSYSTEM_EFI_APPLICATION`.
- No hosted libc / Boehm GC / V panic-runtime symbols in either binary.
- Both boots print `AEGIS P0 OK` in QEMU/OVMF (`X64_BOOT_PASS`,
  `AA64_BOOT_PASS`); `v test src/core` passes.
- Note: bit-for-bit reproducibility across repeated runs is still to be
  asserted in CI; image hashes vary only with the compiled C when source or
  codegen changes.

## P1 — Core loader + Loom handoff (x86_64 complete, 2026-12-24)

Delivered:
- UEFI protocol bindings in `src/efi/efi.h` + `entry.c`: System Table, Boot
  Services, memory map/pages/pool, `ExitBootServices`, Simple File System /
  File Protocol (handle enumeration + read-to-EOF), `LoadedImage`, console.
- `src/core/elf.v`: checked ELF64 header/phdr/bounds parser (4 host tests).
- `src/core/limine.v`: request scanner + ID table + EFI→Limine memmap types.
- `src/core/pagetables.v`: x86_64 4-level index/entry helpers.
- `src/main.v`: ELF segment load, 4 KiB kernel mappings with PT_LOAD
  permissions, 2 MiB HHDM (full low 4 GiB incl. MMIO) + identity map,
  Limine responses (base rev 2, memmap as pointer array, HHDM, 1-CPU SMP,
  bootloader info, firmware type, executable address), final memory map and
  `ExitBootServices`, x86_64 handoff trampoline (GDT, CR0/CR4/EFER, RFLAGS).
- `aegis_vheap_init`: pre-reserved bump arena for V's `memdup`, avoiding any
  boot-service call after `ExitBootServices`.

Exit criteria met:
- `v test src/core`: 4 passed, 4 total.
- `v run tools/build.v --test`: both PE images build; `X64_LOOM_BOOT_PASS`
  (Loom reaches `pmm`, `bootfs`, `vfs`, `exec /boot/boot` with no faults) and
  `AA64_LOADER_STARTED`.
- Completed since: aarch64 handoff (`AA64_HANDOFF_PASS`), x86_64 SMP AP
  startup via ACPI MADT + INIT/SIPI (`X64_SMP_PASS`), extended Limine rev 6
  responses (cmdline, EFI ST/memmap, kernel file, stack size, entry point,
  boot time, RSDP, SMBIOS, paging mode).
- Remaining within P1: aarch64 SMP AP startup, framebuffer/GOP, TPM event log,
  entropy, performance timestamps, and IOMMU policy.

## P2 — Authenticated boot (core complete, 2026-12-24)

Delivered:
- `src/core/sha256.v` + NIST vector tests (empty, "abc", 55/64/67-byte inputs).
- `src/core/manifest.v`: 96-byte canonical binary manifest with strict field
  validation and digest computation (host + target).
- `tools/sign.v`: generates `build/aegis.mft` and `build/enrolled_hash.v`.
- `tools/build.v --enroll`: pins the manifest SHA-256 into the loader PE;
  `--verified-local` builds an explicitly dev-only variant that enforces
  manifest/kernel hashes without requiring the UEFI Secure Boot variable.
- `src/efi/entry.c`: `SecureBoot`/`SetupMode` UEFI variable check and
  `EFI_TCG2_PROTOCOL.HashLogExtendEvent` measurement into PCR 11
  (`AEGIS_MANIFEST`, `AEGIS_KERNEL`, EV_IPL, canonical order per UAPI.5).
- Fail-closed codes: `0x40` Secure Boot inactive, `0x41` bad manifest,
  `0x42` enrolled digest mismatch, `0x43` hash failure, `0x44` kernel digest
  mismatch, `0x45` required TPM unavailable.

Remaining:
- TPM NV monotonic anti-rollback counter and OS-side bless service.
- BLS fixed-width boot counting / A/B assessment.
- Full Secure Boot signing + swtpm QEMU suite (requires `sbsign` +
  `virt-fw-vars`, or in-UEFI key enrollment).
- `.sbat` section and signed expected-PCR policy (`.pcrsig`).

## P3 — Multi-OS and UX

Deliverables:
- BLS Type #1/#2 + UKI + PE addons; Multiboot2; chainload.
- Signed graphical menu module (GOP, keyboard/pointer, theme/icon resources),
  boot-order management, tamper-evident TOTP/HOTP display option.
- Fast path stays menu-free under signed policy.

Exit criteria:
- Linux UKI boots under authenticated mode; Windows/EFI Shell chainload works
  under Secure Boot; menu never loads in authenticated fast path.

## P4 — Hardening, fuzzing, breadth

Deliverables:
- libFuzzer/AFL harnesses for every parser in the native host build; ASan/UBSan
  CI; golden fixture parity suite.
- Signed addon ABI + SDK; ext4/XFS/Btrfs and HTTP/PXE boot as unsigned/addon
  only; deterministic reproducible build CI.

Exit criteria:
- Fuzz corpus runs without crashes/overflows for a defined budget; negative
  QEMU suite remains green; both architectures produce identical binaries
  from identical inputs across machines.

## Risks and open decisions

| Risk / decision | Mitigation / choice |
|---|---|
| Windows V rejects `-freestanding` (confirmed in `loom/README.md`) | Use `-os vinix -target-libc-headers` path from `apple-boot/compile-v.py`; validate on Windows in P0, standardize on WSL for LLVM build |
| No `uefi` module in V `vlib` | Write thin UEFI protocol bindings in `src/efi/`; keep ABI surface minimal |
| V's generated C is not formally memory-safe | Tiny parser set + bounded readers + ASan/UBSan/fuzzing + no config language |
| Limine rev 5/6 IOMMU rule conflicts with DMA protection by default | Preserve IOMMU by default, document as Aegis extension (decision in `02-design.md`) |
| TPM NV write endurance | Monotonic version written only on OS upgrade, never per boot |
| Confidential computing guests (TDX/SEV/CCA) | Out of scope v1; same limitation as Limine |
