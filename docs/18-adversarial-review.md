# Adversarial review round 1 (2026-12-25)

Independent finders (correctness/spec, security/robustness, sibling consistency,
test coverage) produced 16 deduplicated candidate findings, each checked by 3
adversarial refuters. All 16 survived refutation and were fixed:

| # | Area | Defect | Fix |
|---|------|--------|-----|
| 1 | x86_64 SMP | Far-jump targets 2/3 bytes short; APs faulted before long mode | Correct immediates `0x7026`/`0x7072`, per-AP `lgdt` |
| 2 | Limine | `stack_size`/`entry_point` payload read at `revision` (+32) | Read +48 |
| 3 | Limine | `limine_framebuffer` shifted +8 (NULL `address`, bogus geometry) | Emit spec layout: `address@0`, `width@8`, … masks@35..40 |
| 4 | TPM | `EFI_TCG2_EVENT` header fields 2 bytes early; PCR 11 never extended | HeaderVersion@8, PCRIndex@10, EventType@14, EV_IPL |
| 5 | TPM | `TPM2_NV_Read` little-endian, wrong auth/size/offset and response offset | Big-endian command (35 B), version at `resp+12`, `0x14a` NV-uninit |
| 6 | Limine | `limine_file` 96 vs 112 bytes, uninitialized revision/UUIDs | Allocate + zero 112 bytes |
| 7 | Addon | `select_payload(0)` could not veto chainload when `allow_chainload` set | Track `addon_ran`; chainload only when `selected_slot == 1` |
| 8 | TPM | `require_tpm` accepted `EFI_VOLUME_CORRUPTED`; dead `st_m == 3` | Fail closed on any non-zero status |
| 9 | x86_64 W^X | Kernel gap pages between PT_LOAD mapped RWX | Unmapped gaps; enforce W^X |
| 10 | SMP ABI | x86_64 `rdi` pointed at `goto_address`; aarch64 `x0` double-added HHDM | Pass HHDM `limine_smp_info*` in `rdi`/`x0` |
| 11 | x86_64 SMP | Shared low-memory patch slots overwritten across APs | Relocated trampoline/patch to `0x8000`/`0x9000` (away from EDK2's AP workspace), serialize INIT/SIPI with delays so each AP loads its stack/info before overwriting slots |
| 12 | Test gate | `X64_SMP_PASS` checked only MADT-derived `cpus: 4` | Added `tools/qemu_x64_smp_probe_test.sh`: all APs set `extra_argument=1` in their `limine_smp_info`, verified by `X64_AP_SMP_PASS` |
| 13 | Test gate | `SECUREBOOT_MEASURED_PASS` never read PCR 11 / event log | Added `require_tpm` fail-closed negative gate |
| 14 | Test gate | ASan/UBSan seed magic typo + cumulative mutation never reached deep loops | Reseed structured headers each case (6000 cases) |
| 15 | Test gate | CI `v test src/core` silently skipped 3 loom-fixture tests | Build loom before tests; accept `loom/` path |
| 16 | Test gate | All CI enrolled builds used `--verified-local`, skipping SB check | Added `tools/secureboot_policy_test.sh` (0x40 off / AUTH on) |

Fixing #16 uncovered an additional real defect: `aegis_get_global_u8` used
`ascii_to_ucs2`, which uppercased UEFI variable names; `SecureBoot` and
`SetupMode` are case-sensitive, so `aegis_secure_boot_active()` always returned
false. Fixed by copying ASCII names verbatim to UCS-2.

Also fixed `memdup_noscan` prototype availability via `src/efi/v_runtime.h`.

## New gates
`SECUREBOOT_POLICY_PASS`, `SECUREBOOT_REQUIRE_TPM_PASS`,
`ASAN_UBSAN_FUZZ_PASS` (structured seeds).

## Follow-up work (user "Do all")
- x86_64 AP startup fully fixed and verified (`X64_AP_SMP_PASS`): EDK2 MP
  Services APs are reclaimed by its `ExitBootServices` handler, so Layer 0 now
  releases APs with INIT/SIPI (vector 8) **after** EBS into a relocated
  trampoline at `0x8000` with patch slots at `0x9000`. Fixed trampoline EFER
  (`LME|NXE = 0x900`, NXE is bit 11), CR0 CD/NW/PG/WP, far-jump entry offsets,
  and Limine AP-entry GPR zeroing / `RFLAGS=0x2`. MP Services path removed.
- swtpm test order fixed (daemon started before first TPM boot); PCR 11 check
  added via `tpm2_pcrread sha256:11` when the host SMM TPM phase runs.
- BLS Type #1 fixed-width config parser (`core.parse_bls_config`) + developer
  mode `\loader\entries\*.conf` options wired into the Multiboot2 cmdline tag
  (`MB2_HANDOFF_PASS` with `aegis.bls=1`), plus ASan/UBSan coverage.

## Residual (documented, not fixed)
swtpm NV anti-rollback remains blocked by this host's QEMU/OVMF SMM TPM hang
(`ANTIROLLBACK_SWTMP_BLOCKED`). PSCI HVC-first/SMC-fallback conduit assumption
on aarch64 EL3-only firmware, extra filesystems beyond UEFI Simple File System
Protocol, and raw Linux bzImage/initrd handoff remain documented residuals.
Both x86_64 (`X64_AP_SMP_PASS`) and aarch64 (`AA64_SMP_PASS`) SMP are fully
verified with three APs reaching the kernel handler.
