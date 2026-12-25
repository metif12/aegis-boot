#!/bin/bash
# SPDX-License-Identifier: MIT
# Developer-mode Multiboot2 handoff test: \mb2.elf loaded via ELF64 loader,
# valid Multiboot2 header verified, MBI2 built with cmdline + memory map,
# entered in x86_64 long mode with Multiboot2 registers.
set -e
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

IMG=build/disk_mb2.img
rm -f "$IMG"
mformat -i "$IMG" -C -h 64 -s 32 -t 64 ::
mmd -i "$IMG" ::/EFI
mmd -i "$IMG" ::/EFI/BOOT
mcopy -i "$IMG" build/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
mcopy -i "$IMG" build/mb2_kernel.elf ::/mb2.elf
mmd -i "$IMG" ::/loader
mmd -i "$IMG" ::/loader/entries
printf 'title Aegis BLS\r\nlinux mb2.elf\r\noptions aegis.bls=1\r\n' > build/aegis.conf
mcopy -i "$IMG" build/aegis.conf ::/loader/entries/aegis.conf

rm -f build/serial_mb2.log
"$AEGIS_TIMEOUT" 45 "$AEGIS_QEMU_X64" \
  -machine q35 -m 256 -vga std \
  -bios "$AEGIS_OVMF" \
  -drive "file=$IMG",format=raw \
  -display none -serial file:build/serial_mb2.log -monitor none \
  > build/qemu_mb2.log 2>&1 || true
grep -q 'MB2_OK' build/serial_mb2.log && grep -q 'aegis.bls=1' build/serial_mb2.log && echo "MB2_HANDOFF_PASS" || {
    echo "MB2_HANDOFF_FAIL"
    tail -c 600 build/serial_mb2.log | cat -v
    exit 1
}
