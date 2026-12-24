# P1 implementation notes (in progress)

## Loom's handoff contract (verified from `loom/target/loom.elf` and `kernel/`)

- ELF64 EXEC x86-64, entry `0xffffffff8001f1b6`, 9 program headers, 4 PT_LOAD.
- All PT_LOAD `p_vaddr == p_paddr` at `0xffffffff80000000+`; link address is
  the virtual address, so Aegis chooses a physical base and maps
  `vaddr -> kbase + (vaddr - min_vaddr)` (slide 0).
- `.limine_requests` is PT_LOAD #0 at file offset `0x1000` and contains exactly
  4 tags: base revision 2, memmap, hhdm, smp.
- `limine_base_revision.revision` must be zeroed to signal support.
- `limine_smp_response` needs `bsp_lapic_id`, `cpu_count`, and a pointer array
  of `limine_smp_info`; Loom's `ap_start` writes `goto_address` for non-BSP
  CPUs. P1 provides a single-CPU response; AP startup via ACPI MADT + SIPI
  remains to be added.

## Freestanding V runtime facts discovered in P1

With `-no-builtin -no-closures -enable-globals -os vinix -target-libc-headers
-nofloat -gc none -manualfree`, V's generated C requires these symbols from
`src/efi/entry.c`:
- `memcpy`, `memmove`, `memset`, `memcmp`, `strlen`, `strcmp`
- `memdup` (V heap allocation for escaped fixed arrays; backed by UEFI
  `AllocatePool`)
- `v_fixed_index(int, int)` and `v_fixed_index_u64(u64, u64)` (fixed-array
  bounds checks; fail closed via `aegis_fail`)
- `__chkstk` (MSVC-ABI large stack-frame probe; no-op on UEFI's fixed stack)

Minimal `src/efi/include/{inttypes.h,stdio.h,string.h}` shims satisfy V's
unconditional hosted header includes under `-nostdlibinc -isystem`.

## UEFI quirks measured on OVMF (Ubuntu edk2 2024.02)

- `EFI_FILE_PROTOCOL.GetInfo(EFI_FILE_INFO_ID)` returns `EFI_UNSUPPORTED` on
  this firmware's FAT driver; reading to EOF in bounded chunks is used instead.
- `EFI_SIMPLE_FILE_SYSTEM_PROTOCOL` is discovered by enumerating
  `LocateHandleBuffer(ByProtocol, ...)` rather than assuming
  `LoadedImage.DeviceHandle` exposes it directly.
- Paths passed to `Open` need a leading backslash (`\LOOM.ELF`); uppercase
  conversion avoids case-sensitivity differences.
- The EFI memory map contains a 12 GiB `EfiReservedMemoryType` region starting
  at `0xfd00000000`; HHDM sizing must only consider RAM-bearing types (1..7),
  otherwise page-table allocation explodes.
- `ExitBootServices` requires a **fresh** `MapKey`: every `AllocatePages`,
  `AllocatePool`, and `ConOut->OutputString` call can invalidate the key, so the
  final `GetMemoryMap` must be the last UEFI call before `ExitBootServices`.
- Clearing `g_con_out` before `ExitBootServices` hides any EBS error; keep it
  until EBS succeeds. This exposed `EFI_INVALID_PARAMETER` from a stale key.
- Direct 16550A COM1 writes from the loader require clearing DLAB (LCR at
  `0x3fb = 0x03`), because OVMF may leave the line control register in divisor
  latch mode; otherwise debug bytes vanish while UEFI ConOut works fine.

## Current P1 blocker (diagnosis in progress)

After a fresh `GetMemoryMap` immediately before `ExitBootServices`, OVMF reports
`#UD (Invalid Opcode)` at `RIP=0xB0000`, `CS=0x38` (firmware code selector),
`RFLAGS=0x46` (interrupts disabled) during/after `ExitBootServices`. The
trampoline address (`~0xdd2a860`) and PML4 (`~0xcc97000`) are printed before EBS,
so the fault occurs in firmware context before our handoff trampoline runs.
Next step: print the computed Limine request physical addresses to rule out a
stray `aegis_write64` corrupting firmware memory, then verify the final memory
map buffer size/key handling.
