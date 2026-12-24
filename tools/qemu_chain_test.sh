#!/bin/bash
# SPDX-License-Identifier: MIT
# Verify Aegis's firmware-verified chainload path with a minimal test PE.
set -e
cd /mnt/c/Users/MR/Projects/aegis-boot

rm -f build/disk_chain.img
mformat -i build/disk_chain.img -C -h 64 -s 32 -t 64 ::
mmd -i build/disk_chain.img ::/EFI
mmd -i build/disk_chain.img ::/EFI/BOOT
mmd -i build/disk_chain.img ::/EFI/AEGIS
mcopy -i build/disk_chain.img build/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
mcopy -i build/disk_chain.img build/CHAIN.EFI ::/EFI/AEGIS/CHAIN.EFI

cp /usr/share/OVMF/OVMF_VARS_4M.fd build/OVMF_VARS_chain.fd
/usr/bin/timeout 45 /usr/bin/qemu-system-x86_64 \
  -machine q35 -m 256 \
  -bios /usr/share/ovmf/OVMF.fd \
  -drive file=build/disk_chain.img,format=raw \
  -display none -serial file:build/serial_chain.log -monitor none \
  > build/qemu_chain.log 2>&1 || true

grep -q 'CHAINLOAD OK' build/serial_chain.log && echo "P3_CHAINLOAD_PASS" || {
    echo "P3_CHAINLOAD_FAIL"
    tail -c 400 build/serial_chain.log
    exit 1
}
