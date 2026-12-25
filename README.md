# Aegis

A memory-safer, measured, fast UEFI bootloader written in V.

**Goal:** be better than every existing bootloader *simultaneously* on security,
speed, correctness, protocol breadth, and UX — without putting optional
features into the trusted computing base.

**First consumer:** [Loom](https://github.com/metif12/loom) (Plan 9-inspired
microkernel in V, currently boots via Limine base revision 2). **Scope:** general
purpose — any Limine kernel, Linux (BLS/UKI), Multiboot2, and UEFI chainload
for Windows/macOS.

**Targets:** UEFI `x86_64-unknown-uefi` (`BOOTX64.EFI`) and
`aarch64-unknown-uefi` (`BOOTAA64.EFI`).

## Design in one paragraph

A tiny, static, signed V core (no config language, no shell, no font/image
parsers) is authenticated by UEFI Secure Boot. It verifies one canonical signed
boot manifest covering kernel, initrds/modules, cmdline, DTB, policy, and a
monotonic anti-rollback version; measures the exact boot state into TPM PCRs
per UAPI.7; performs A/B boot assessment; and hands off via Limine base rev 6
(or BLS/UKI, Multiboot2, chainload). Optional features — graphical menu,
themes, extra filesystems, network boot, ACPI fixups — are signed, measured PE
addons, so they add breadth without enlarging the authenticated attack surface.

## Documentation

- [Research: bootloader landscape and failure modes](docs/01-research-landscape.md)
- [Architecture and security design](docs/02-design.md)
- [Roadmap and exit gates](docs/03-plan.md)
- [V and toolchain feasibility](docs/04-v-feasibility.md)
- [Primary sources](docs/05-sources.md)

## Status

- [x] Research and design (P0 planning complete)
- [x] P0: V → UEFI PE spike for both architectures (both boot in QEMU/OVMF)
- [x] P0 host parser tests (`v test src/core`)
- [x] P1: x86_64 and aarch64 core loaders hand off to kernels in QEMU/OVMF
- [x] P1: extended Limine rev 6 responses (cmdline, EFI ST/memmap, kernel file,
  stack size, entry point, boot time, RSDP, SMBIOS, paging mode)
- [~] P1: x86_64 SMP AP discovery + INIT/SIPI trampoline (`X64_SMP_PASS` proves
  MADT discovery/BSP boot; QEMU/EDK2 AP execution residual in docs/18)
- [x] P1: aarch64 SMP AP startup (ACPI MADT GICC + PSCI CPU_ON, `AA64_SMP_PASS`)
- [x] P2: canonical SHA-256 manifest (header + signed cmdline), enrolled
  digest, Secure Boot + TPM PCR 11, SBAT, TPM NV anti-rollback check
- [x] P2: BLS fixed-width boot counting core, full Secure Boot PKI + policy
  suites (`SECUREBOOT_MEASURED_PASS`, `SECUREBOOT_POLICY_PASS`,
  `SECUREBOOT_REQUIRE_TPM_PASS`); swtpm NV phase blocked on WSL QEMU SMM
- [x] P3: firmware-verified UEFI chainload with signed-manifest policy gate
- [x] P3: developer-mode BLS/UKI discovery (`\EFI\Linux\*.efi`), BLS fixed-width
  boot-count assessment, GOP framebuffer + extended Limine rev 6 responses
- [x] P3: signed addon ABI (manifest-pinned digest, firmware Authenticode,
  versioned payload-selection protocol) + signed graphical GOP menu addon
  (`MENU_ADDON_PASS`)
- [x] P3: developer-mode Multiboot2 (x86_64 long mode, `MB2_HANDOFF_PASS`)
- [x] P3: BLS Type #1 config parser (`title`/`linux`/`initrd`/`options`,
  fixed-width, developer-mode cmdline wiring, `MB2_HANDOFF_PASS` with BLS options)
- [x] P4: deterministic host parser fuzz corpus + manifest tamper property
- [x] P4: reproducible GitHub Actions CI (pinned V 0.5.3 `weekly.2026.50`,
  dual-arch PE link, all QEMU/OVMF and Secure Boot gates)
- [x] P4: CI fuzzing with ASan + UBSan (`ASAN_UBSAN_FUZZ_PASS`)
- [ ] P4: extra filesystems

## Build

See [docs/04-v-feasibility.md](docs/04-v-feasibility.md). In short, V generates
a freestanding C translation unit, and LLVM 18 in WSL compiles and links it as
a UEFI PE application.

```sh
make            # build both BOOTX64.EFI and BOOTAA64.EFI
make test       # host parser tests
```

## License

MIT — see [LICENSE](LICENSE).
