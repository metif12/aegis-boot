# P1 results (x86_64 Loom boot, 2026-12-24)

## Measured gate

- `v test src/core`: 4 passed, 4 total (`bits`, `elf`, `limine`, `pagetables`).
- `v run tools/build.v --test`: `BOOTX64.EFI` (14336 B),
  `BOOTAA64.EFI` (12288 B), `X64_LOOM_BOOT_PASS`, `AA64_LOADER_STARTED`.
- QEMU q35 + OVMF serial log from Loom:
  `LOOM booting`, `vinit done`, `heap works`, `M0 skeleton: V kernel on amd64`,
  `memmap entries: <N>` with valid typed descriptors, `cpus: 1 (bsp lapic 0)`,
  `pmm: free pages: 39651`, `bootfs files:`, `heap map ...`,
  `vfs read: hello from bootfs`, `exec /boot/boot: entry 0x... segments 4`.

## Bugs found and fixed (all proven by boot/test)

1. **V runtime symbols**: `-no-builtin` generated C needs `memcpy`,
   `memmove`, `memset`, `memcmp`, `strlen`, `strcmp`, `memdup`,
   `v_fixed_index`, `v_fixed_index_u64`, `__chkstk` in `entry.c`.
2. **`EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL.Reset` ABI**: takes two args
   `Reset(This, ExtendedVerification)`, not one.
3. **Stale `MapKey`**: `AllocatePages`/`AllocatePool`/`ConOut->OutputString`
   invalidate the EFI memory map key; final `GetMemoryMap` must immediately
   precede `ExitBootServices`, and `g_con_out` must not be cleared before EBS.
4. **Post-EBS boot-service call**: V's `memdup` initially called
   `g_bs->AllocatePool` when the fixed memmap array was first used after EBS.
   Replaced with a pre-reserved 256 KiB bump arena (`aegis_vheap_init`).
   This was the root cause of OVMF `#UD` at `0xB0000`.
5. **Limine pointer arrays**: `limine_memmap_response.entries` and
   `limine_smp_response.cpus` are arrays of **HHDM pointers** to structs,
   not contiguous structs. Loom initially read garbage memmap entries.
6. **HHDM coverage**: Loom base rev 2 accesses LAPIC MMIO via HHDM
   (`0xffff8000fee000f0`); HHDM now maps the full low 4 GiB (2 MiB pages)
   plus all RAM above.
7. **Memmap overlap**: split any EFI descriptor overlapping the loaded kernel
   region before emitting the `EXECUTABLE_AND_MODULES` entry.
8. **Firmware FAT quirks**: `EFI_FILE_INFO.GetInfo` unsupported on OVMF FAT;
   read-to-EOF with a 16 MiB ceiling is used. SFS handles are discovered via
   `LocateHandleBuffer(ByProtocol)`; paths need a leading backslash.
9. **Reserved 12 GiB MMIO descriptor**: HHDM sizing only considers
   RAM-bearing EFI memory types 1..7.
