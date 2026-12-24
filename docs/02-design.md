# Aegis architecture and security design

## 1. Design thesis

Existing bootloaders force a trade-off: breadth (GRUB, rEFInd, OpenCore) vs
small TCB (systemd-boot) vs clean handoff (Limine) vs verified root of trust
(Heads, AVB) vs speed (LinuxBoot). Aegis resolves the trade-off by **strict
layering**: only Layer 0 is in the authenticated trust path, and every optional
capability is a signed, measured addon.

```
┌──────────────────────────────────────────────────────────────────────┐
│ UEFI firmware (Secure Boot, TCG2, GOP,[SFS, LoadImage, RNG)          │
│   measures Layer 0 into PCR 4; verifies PE Authenticode signature     │
└───────────────────────────────┬──────────────────────────────────────┘
                                │ EfiMain(image_handle, system_table)
┌───────────────────────────────▼──────────────────────────────────────┐
│ LAYER 0 — static signed core  (V, no GC, no libc, no config language) │
│  • UEFI protocol bindings + GOP/serial console                        │
│  • GPT + minimal FAT / UEFI Simple File System                        │
│  • canonical binary manifest parser (fixed-offset TLV, bounded)      │
│  • PE/ELF loader, FDT reader, SHA-256/BLAKE3, signature check        │
│  • TPM2 measurement (PCR 5/11/12/13) + event log capture             │
│  • anti-rollback (TPM NV monotonic version), A/B boot assessment      │
│  • Limine rev 6 / BLS-UKI / Multiboot2 / chainload handoff            │
│  • fast path: no menu, no splash, no unused-device probing            │
└───────────────────────────────┬──────────────────────────────────────┘
                                │ signed addon ABI
┌───────────────────────────────▼──────────────────────────────────────┐
│ LAYER 3 — signed, measured PE addons (outside core TCB)               │
│  graphical menu / themes / icons │ ext4/XFS/Btrfs │ HTTP/PXE boot     │
│  ACPI & SMBIOS fixups │ vendor drivers │ boot-order management        │
└──────────────────────────────────────────────────────────────────────┘
```

## 2. Operating modes

| Mode | When | Policy |
|---|---|---|
| **Authenticated** | Secure Boot active, not Setup Mode, enrolled trust anchor | Layer 0 verifies manifest + every payload + every addon; anti-rollback enforced; no cmdline override; no menu editing; diagnosis via red/fail screen with signed error code |
| **Verified-local** | No Secure Boot, but enrolled hash/key present | Same payload verification and measurements as above, but cannot defend against replacing Layer 0 itself; for local testing / measured dev machines |
| **Developer / unsigned** | Explicit opt-in, no enrolled anchor | Full breadth: interactive editor, unsigned addons, extra filesystems, network boot; status prominently displayed |

Mode is an input to policy, not a build-time toggle that weakens authenticated
mode (systemd-boot's `UEFI_SECURITY.md` principle: *"There are no build time or
runtime configuration options that can be set to weaken the security model of
these components when SecureBoot is enabled"*).

## 3. Canonical boot manifest (Layer 1)

One signed binary file (`/EFI/AEGIS/boot.mft`) plus optional detached signature
or embedded Authenticode section:

```
header (fixed 64 bytes, magic "AEGSMFT1", version, flags, total_len)
policy:
  default_entry_id, timeout_us, assessment_tries, min_version
  required_pcr_banks, signed_pcr_policy (expected PCR 11/12/13 digests + sig)
entries[]:                       # each fixed-offset TLV, length-bounded
  id, title (ASCII/UTF-8 bounded), version_counter (u64)
  kernel { path, size, sha256, blake3, load_addr, entry_offset }
  modules[] { path, size, sha256, role, cmdline_string }
  cmdline { bytes, sha256 }      # authenticated; no external override in SB
  dtb { path, size, sha256 }     # optional
  protocol { limine_rev | bls_uki | multiboot2 | chainload }
  addons[] { path, size, sha256, capability_mask }
footer: signature(s) + enrolled config hash (BLAKE2b-512/BLAKE3-128 style)
```

Rules:
- **No text grammar in the authenticated path.** Every field is length-prefixed
  and validated before allocation; all arithmetic is overflow-checked.
- **Canonical order** for PE sections/manifest fields is fixed so PCR values
  are precomputable and reproducible (UAPI.5 principle).
- **Single measurement owner:** cmdline goes into PCR 12 exactly once; UKI-like
  components into PCR 11 exactly once.
- **Boot counting safety:** A/B counters live in the *signed manifest entry
  name* or an authenticated counter field, so an attacker cannot reset a
  failed/untrusted entry into default. Filename counter updates remain
  fixed-width atomic renames (BLS rule for FAT32 long filenames).

## 4. Trust chain and anti-rollback

1. Firmware verifies Aegis PE (`BOOTX64.EFI` / `BOOTAA64.EFI`) against `db`,
   extends PCR 4. Aegis carries an `.sbat` section for generation revocation.
2. Aegis refuses authenticated mode if Secure Boot is off or in Setup Mode.
3. Aegis verifies the manifest signature against an enrolled key or hash
   pinned into the signed PE (the `vinix/tools/verified-boot` enrollment
   pattern, generalised to a full manifest).
4. Aegis checks `version_counter >= TPM NV monotonic version`; on successful
   boot of a new version, the OS-side service (analogous to
   `systemd-bless-boot`) advances the NV counter **once per upgrade**, never
   per boot (BLS warns NVRAM is low-quality flash).
5. Before `ExitBootServices()`, Aegis extends PCR 5 (manifest metadata),
   PCR 11 (kernel/initrd/UKI components in canonical order), PCR 12 (cmdline
   once), PCR 13 (sysext/module images), and captures the TCG2 event log into
   bootloader-reclaimable memory for the Limine TPM event log response.
6. Optional Heads-style tamper evidence: a TPM-sealed TOTP/HOTP secret bound
   to those PCRs, displayed at boot for user/phone or hardware-key comparison.
   Unlike Heads, kernel updates change one signed bundle, not N separate
   hashes requiring manual re-signing.

## 5. Handoff protocols

### Limine (primary)
Implement **base revision 6** request/response semantics from
`limine-protocol/PROTOCOL.md`, including:
- requests delimiter markers honoured strictly (rev ≥2),
- base revision tag written to 0 when supported,
- ELF `PT_LOAD` mapping with PF_X/PF_W permissions, higher-half placement
  (`>= 0xffffffff80000000`), physical contiguity, uniform slide,
- HHDM with rev-6 restrictive region selection, PAT/MAIR/PBMT caching rules,
- strict x86-64 / aarch64 machine state (GDT, CR0/CR4/EFER, RFLAGS=2,
  IDTR/LDTR/TR zero, masked PIC/IO-APIC, A20 open),
- memory map sorted, typed, usable/reclaimable 4 KiB aligned,
- SMP trampoline (needed by Loom: `limine_smp_request`),
- optional features: framebuffer, cmdline, kernel file, modules, RSDP,
  SMBIOS, EFI sys table, EFI memmap, DTB, TPM event log, entropy,
  performance timestamps, TSC frequency.

**Loom compatibility check:** `loom/kernel/kernel.v` declares
`LimineBaseRevision{revision: 2}` and requests `memmap`, `hhdm`, `smp`.
Implementing rev 6 satisfies all three plus future needs.

**IOMMU decision (open):** Limine base rev ≥5 *mandates* disabling VT-d/AMD-Vi
unless the kernel sends `LIMINE_X86_64_KEEP_IOMMU_REQUEST`. Aegis is
security-first and wants DMA protection preserved by default. Options:
(a) advertise rev 4 to strict-ABI kernels while keeping IOMMU on, or
(b) implement rev 6 with "preserve IOMMU by default" as a documented Aegis
extension. Recommendation: (b), because no kernel is harmed by IOMMUs staying
enabled and it eliminates a firmware DMA-protection gap.

### Other protocols
- **BLS Type #1/#2 and UKI** (UAPI.1 / UAPI.5): discover `/loader/entries/*.conf`
  and `/EFI/Linux/*.efi`, PE addons, `.osrel`/`.cmdline`/`.initrd`/`.dtb`
  sections, fixed-width boot counting and sorting; in authenticated mode Type #1
  entries are accepted only when covered by the signed manifest.
- **Multiboot2**: tag parsing, memory map, framebuffer, modules, cmdline.
- **UEFI chainload**: `LoadImage`/`StartImage` so firmware performs
  Authenticode verification of Windows/macOS/EFI Shell.
- **FDT**: `/chosen` fixups, overlay application (in signed addon).

## 6. Correctness strategy (V-specific)

V is memory-*safer* than C (bounds checks, no implicit pointer arithmetic,
`!T`/`?T` errors), but generated C still uses raw pointers at the UEFI ABI
boundary. Therefore correctness is enforced structurally:

- **Bounded parsers:** every external input (UEFI tables, GPT, FAT, PE, ELF,
  FDT, manifest) goes through a small set of checked readers with explicit
  length/overflow checks, zero recursion, and fixed upper bounds.
- **One codebase, two builds:** the same V modules compile to (1) the UEFI PE
  target and (2) a native host test binary; parser fuzzing with libFuzzer/AFL
  on the host build; ASan/UBSan in CI.
- **Golden fixture parity:** frozen binary fixtures checked against known-good
  outputs (the `apple-boot/tests/fixture-parity.py` pattern).
- **Negative runtime tests in QEMU/OVMF + swtpm:** tampered manifest, kernel,
  initrd, cmdline, DTB, unsigned addon, rolled-back version, Secure Boot off —
  all must fail closed.
- **Reproducible bit-for-bit builds** with pinned clang/lld and deterministic
  timestamps (Heads/LinuxBoot pattern).

## 7. Explicit non-goals (v1)

- Legacy BIOS / CSM
- Confidential-computing guests (Intel TDX, AMD SEV, Arm CCA) — also
  unsupported by Limine
- Replacing platform firmware (coreboot/LinuxBoot territory)
- Implementing cryptographic primitives *inside* Layer 0 when UEFI
  `LoadImage` verification suffices; V `vlib/crypto` is used for manifest
  hashing/signature verification and TPM measurements
