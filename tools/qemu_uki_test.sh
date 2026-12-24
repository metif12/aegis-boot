#!/bin/bash
# SPDX-License-Identifier: MIT
# Verify BLS/UKI discovery in developer mode (EFI\Linux\*.efi via LoadImage).
set -e
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

IMG=build/disk_uki.img
rm -f "$IMG"
mformat -i "$IMG" -C -h 64 -s 32 -t 64 ::
mmd -i "$IMG" ::/EFI
mmd -i "$IMG" ::/EFI/BOOT
mmd -i "$IMG" ::/EFI/Linux
mcopy -i "$IMG" build/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
mcopy -i "$IMG" build/CHAIN.EFI ::/EFI/Linux/test.efi

rm -f build/serial_uki.log
"$AEGIS_TIMEOUT" 45 "$AEGIS_QEMU_X64" \
  -machine q35 -m 256 -vga std \
  -bios "$AEGIS_OVMF" \
  -drive file="$IMG",format=raw \
  -display none -serial file:build/serial_uki.log -monitor none \
  > build/qemu_uki.log 2>&1 || true
grep -q 'CHAINLOAD OK' build/serial_uki.log && echo "UKI_DISCOVERY_PASS" || {
    echo "UKI_DISCOVERY_FAIL"
    tail -c 600 build/serial_uki.log | cat -v
    exit 1
}
