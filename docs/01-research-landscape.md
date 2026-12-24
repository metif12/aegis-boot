# Research: bootloader landscape and failure modes

Primary sources are indexed in [05-sources.md](05-sources.md). Statements below
are grounded in those sources (project READMEs, protocol specs, UAPI specs,
CVE records, and security posture documents), not in general impressions.

## 1. Taxonomy

| Family | Examples | Role |
|---|---|---|
| PC boot managers | GRUB2, systemd-boot, rEFInd, Clover, OpenCore | Discover OS entries, present menu, load kernel/handoff |
| Kernel-protocol loaders | Limine, Rust `bootloader`, systemd-stub, Linux EFI stub | Prepare machine state and hand off to a kernel |
| Embedded / firmware loaders | Das U-Boot, Barebox, coreboot, Libreboot | DRAM + board init, FDT, flash/ROM payloads |
| Firmware-replacement stacks | Heads, LinuxBoot / NERF / u-root | Replace UEFI DXE with Linux + measured runtime |
| Appliance verified boot | Android Verified Boot (AVB), ChromeOS verified boot | Signed hash trees, A/B slots, anti-rollback |

## 2. What each one wins at, and what structurally holds it back

### GRUB2
- **Wins:** unmatched breadth — many filesystems, loopback, LUKS/LVM/RAID,
  network boot, scripting (`grub.cfg`), multiboot, modules loaded at runtime,
  GPG/appended signature checks, TPM measured boot, SBAT, lockdown under Secure
  Boot, generation-based revocation, hardening guide (`--enable-stack-protector`,
  NX, minimal installed modules, disabling network).
- **Loses:** the config file *is code*, and untrusted binary parsers (PF2 fonts,
  PNG, filesystem/network/PE/ELF) run before `ExitBootServices()` in C.
  - **CVE-2020-10713 ("Boot Hole")**: out-of-bounds write in GRUB < 2.06 via a
    crafted string, hijacking verification and bypassing Secure Boot.
  - **CVE-2022-2601**: heap buffer overflow in `grub_font_construct_glyph()`
    via crafted PF2 font (`max_glyph_size` miscalculation), CWE-122/CWE-787,
    CVSS 8.6, Secure Boot bypass.
- **Lesson:** feature breadth and a config scripting language are the attack
  surface. Hardening flags reduce exploitability but do not remove the parsers.

### systemd-boot + systemd-stub
- **Wins:** deliberately tiny security core. From `src/boot/UEFI_SECURITY.md`:
  *"Neither of these components implements cryptographic primitives,
  cryptographic checks, or drivers."* File access is only via UEFI Simple File
  System / File Protocol; authentication is delegated to firmware `LoadImage`
  / Shim. Ships `-fstack-protector-strong` with random canary, RELRO, native PE
  relocations, LTO, NX_COMPAT, SBAT section, fuzzed CI (string functions, BCD
  parser). Implements BLS Type #1/#2, UKI, PE addons, boot counting / automatic
  boot assessment, firmware capsule updates, Boot Loader Interface EFI
  variables, random seed for early entropy, `efi-next-boot` to stabilise PCR 4
  for external OSes, TPM PCR 5/11/12/13 measurements.
- **Loses:** UEFI-only; no anti-rollback; BLS Type #1 entries intentionally
  leave initrds and `options` (cmdline) unauthenticated under Secure Boot for
  compatibility; only Type #1 `devicetree` is disabled under Secure Boot.
  Security policy is *split* across firmware, Shim, stub, and config.
- **Lesson:** delegating verification to firmware and separating policy from
  mechanism is the right architecture; the remaining gap is authenticated
  cmdline/initrd + rollback + a single canonical policy object.

### Limine
- **Wins:** modern, portable, request/response protocol (`PROTOCOL.md`, base
  revisions 0–6): HHDM, strict machine state at entry, PT_LOAD permissions,
  caching rules (PAT/MAIR/PBMT), memory map with typed regions, SMP MP
  trampoline, RSDP/SMBIOS/EFI sys table/EFI memmap/DTB, TPM event log capture
  via `EFI_TCG2_PROTOCOL.GetEventLog()`, bootloader performance timestamps,
  entropy, `x86-64 Keep IOMMU`, TSC frequency, Flanterm params. 5 architectures
  (IA-32, x86-64, aarch64, riscv64, loongarch64), MBR/GPT/unpartitioned,
  FAT12/16/32 + ISO9660, Linux/Limine/Multiboot 1 & 2/chainload.
  Config hash enrollment: BLAKE2b-512 or 128-byte BLAKE3 pinned into the EFI
  binary before signing; under Secure Boot with enrolled config hash, all
  loaded files must carry hashes in their paths and the config editor is
  disabled. FAQ states the philosophy: *"remove the responsibility of parsing
  filesystems and formats, aside from the bare minimum necessities"*.
- **Loses:** no anti-rollback; config hash enrollment is opt-in (without it,
  Secure Boot enforcement is not applied); TDX/SEV/CCA confidential computing
  guests explicitly unsupported; base rev ≥5 mandates disabling IOMMUs unless
  the kernel requests `Keep IOMMU` (DMA-protection tension for a security-first
  loader).
- **Lesson:** the handoff contract is the best in the ecosystem and should be
  implemented as-is; the boot *policy* layer around it is where Aegis improves.

### rEFInd
- **Wins:** graphical icon/theme UX, auto-detection of installed OS kernels,
  built-in EFI boot-order repair to recover from OS "boot coups"
  (`bootorder` tool), `fallback.efi`/`BOOT.CSV` recovery, `refind-mkdefault`.
- **Loses:** breadth of scanning and image/icon handling; relies on Shim for
  Secure Boot; boot-order maintenance is reactive rather than policy-driven.
- **Lesson:** match the UX and boot-order resilience, but gate scanning and
  image parsing behind signed addons.

### OpenCore / Clover
- **Wins:** OpenCore provides ACPI/SMBIOS manipulation, plist policy, Apple
  kernel patching, Apple PE signature verification, SHA-256/RSA, decompression
  primitives, and `OcGuardLib` (safe integral arithmetic, alignment checks,
  UBSan runtime via Clang). Coverity scan in CI.
- **Loses:** large, highly configurable policy surface (plist) and
  Apple-specific complexity.
- **Lesson:** overflow-checked arithmetic and UBSan in CI are worth adopting;
  a small canonical binary policy beats a large human-editable plist for the
  authenticated path.

### Das U-Boot
- **Wins:** board/SoC portability, DRAM init, FDT, BOOTP/TFTP/DHCP with
  randomized retry delay, DFU, sandbox native build for host testing,
  configurable command set (`CONFIG_CMDLINE` off drastically reduces image).
- **Loses:** ROM/stack constraints, board-specific C, no unified verified boot
  model; uncompressed vs compressed image trade-off for boot time.
- **Lesson:** the native **sandbox** test target is an excellent model for
  host-side parser tests and fuzzing.

### coreboot / Heads / LinuxBoot / NERF
- **Wins:** root of trust in write-protected SPI flash; coreboot stages
  (`bootblock` → `verstage` → `romstage` → `ramstage` → payload) measure into
  TPM PCRs; Heads seals disk keys and TOTP/HOTP secrets to PCRs, verifies
  GPG-signed `/boot` manifest with user-controlled smartcard keys, shows a
  6-digit TOTP code ("remote attestation for humans"), supports dm-verity
  read-only root and Shamir secret sharing. LinuxBoot replaces vendor DXE with
  Linux + Go/u-root: Winterfell boot drops from 7 minutes to 20 seconds;
  reproducible bit-for-bit builds; HTTPS pxeboot ~100x faster than TFTP.
- **Loses:** requires owning the flash/firmware; Heads' exact `/boot` hash
  signing forces manual re-signing after every kernel update — the 2024 QubesOS
  design session concluded UKI-style single-artifact updates are the fix;
  NERF/Go and u-root bring their own runtime weight.
- **Lesson:** user-visible tamper evidence + TPM sealing + reproducible builds
  are proven; single-artifact UKI-style bundles solve the re-signing ergonomics.
  Firmware CVE counts (59 in 2024, 69 in 2023; Binarly estimates far more)
  show why minimising reliance on DXE matters.

### Android Verified Boot / ChromeOS
- **Wins:** full-chain verification of all executable code/data, signed hash
  trees (dm-verity) for large partitions, **rollback protection** using
  tamper-evident version storage, defined verification-error recovery states
  (`restart` → `eio`), A/B slots.
- **Loses:** appliance-specific, not a general multi-OS PC boot manager.
- **Lesson:** anti-rollback and defined failure/recovery states are the missing
  primitives in PC bootloaders and should be first-class in Aegis.

### Rust `bootloader` / `uefi-rs`
- **Wins:** memory-safe implementation, shared `BootInfo` struct between
  bootloader and kernel (version-coupled), BIOS + UEFI from one codebase,
  `uefi` crate abstractions over GOP and ExitBootServices.
- **Loses:** experimental; kernel embedded as a static blob; limited protocol
  and OS breadth; no measured boot / anti-rollback / boot assessment.
- **Lesson:** V can play the same role for V kernels while offering a full
  general-purpose feature set.

## 3. Cross-cutting failure modes (what Aegis is designed to eliminate)

1. **Untrusted parsers before `ExitBootServices()`** — fonts, images, config
   scripts, filesystems, network packets in C with no memory protection
   (Boot Hole, PF2 font overflow, systemd-boot arm64/riscv64 advisory).
2. **Config as executable language** — GRUB's `grub.cfg` turns a text file into
   a program; shell history is full of syntax-driven Secure Boot bypasses.
3. **Unauthenticated boot parameters** — cmdline, initrd, DTB loaded from a
   writable ESP; even systemd-boot accepts Type #1 initrds/options under SB.
4. **Rollback to a signed but vulnerable older image** — no PC boot manager
   above enforces a monotonic version.
5. **ESP/FAT32 fragility and NVRAM boot coups** — fixed-width atomic filename
   renames (BLS) avoid FAT long-filename allocation during counter updates;
   avoiding NVRAM writes per boot avoids wearing low-quality flash.
6. **TPR/PCR collision and double measurement** — UAPI.7 documents shared PCRs
   (11, 15), GRUB vs systemd PCR 8/9 usage, and cmdline measured twice when
   systemd-boot + systemd-stub cooperate. Deterministic ordering and a single
   measurement owner fix this.
7. **Firmware DXE bloat** — hundreds of tightly coupled DXE drivers dominate
   boot time and attack surface; a minimal UEFI Boot Services footprint limits
   exposure without requiring firmware replacement.

## 4. UAPI / TCG measurement map adopted by Aegis

From UAPI.7 (Linux TPM PCR Registry):

| PCR | Owner / contents | Aegis behaviour |
|---|---|---|
| 0–3 | Firmware code, data, option ROMs | Firmware-owned; captured in TCG2 event log |
| 4 | Boot loader + drivers/binaries | Firmware measures Aegis PE; Aegis measures signed addons |
| 5 | GPT/partition table + `loader.conf` | Aegis measures manifest path/metadata once, in fixed order |
| 7 | Secure Boot state / trust DB | Firmware-owned; Aegis refuses authenticated mode if Secure Boot is off or in Setup Mode |
| 11 | UKI components | Aegis measures canonical manifest sections in canonical order, matching UAPI.5 |
| 12 | Cmdline, credentials, addons | Aegis measures cmdline once (no double measurement) |
| 13 | Initrd sysext images | Aegis measures each module in manifest order |

Aegis additionally publishes signed expected PCR values (`.pcrsig`-style) so an
OS can unseal secrets or attest remotely against a precomputable state, rather
than only producing a log after the fact.
