#!/bin/bash
# SPDX-License-Identifier: MIT
# Boot BOOTX64.EFI under OVMF and verify the P0 banner on the console.
set -e
cd /mnt/c/Users/MR/Projects/aegis-boot

IMG=build/disk_x64.img
rm -f "$IMG"
mformat -i "$IMG" -C -h 64 -s 32 -t 64 ::
mmd -i "$IMG" ::/EFI
mmd -i "$IMG" ::/EFI/BOOT
mcopy -i "$IMG" build/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
KERNEL_SRC=${AEGIS_KERNEL:-../loom/target/loom.elf}
MFT_SRC=${AEGIS_MFT:-build/aegis.mft}
if [ -f "$KERNEL_SRC" ]; then
    mcopy -i "$IMG" "$KERNEL_SRC" ::/loom.elf
fi
if [ -f "$MFT_SRC" ]; then
    mmd -i "$IMG" ::/BOOT 2>/dev/null || true
    mcopy -i "$IMG" "$MFT_SRC" ::/BOOT/AEGIS.MFT
fi
mdir -i "$IMG" ::/EFI/BOOT

rm -f build/serial_x64.log
/usr/bin/timeout 45 /usr/bin/qemu-system-x86_64 \
  -machine q35 -m 256 -vga std \
  -bios /usr/share/ovmf/OVMF.fd \
  -drive file="$IMG",format=raw \
  -display none -serial file:build/serial_x64.log -monitor none \
  > build/qemu_x64.log 2>&1 || true
cat build/serial_x64.log >> build/qemu_x64.log

echo "--- log size: $(wc -c < build/qemu_x64.log) ---"
cat -v build/qemu_x64.log | tail -40
grep -q 'AEGIS P1 START' build/qemu_x64.log && echo "X64_LOADER_STARTED"
if grep -q 'pmm: free pages:' build/qemu_x64.log && ! grep -q 'FAULT\|AEGIS FAIL' build/qemu_x64.log; then
    echo "X64_LOOM_BOOT_PASS"
fi
