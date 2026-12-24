#!/bin/bash
# SPDX-License-Identifier: MIT
# Verify x86_64 SMP AP startup via ACPI MADT + INIT/SIPI trampoline.
set -e
cd /mnt/c/Users/MR/Projects/aegis-boot

IMG=build/disk_smp.img
rm -f "$IMG"
mformat -i "$IMG" -C -h 64 -s 32 -t 64 ::
mmd -i "$IMG" ::/EFI
mmd -i "$IMG" ::/EFI/BOOT
mcopy -i "$IMG" build/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
mcopy -i "$IMG" ../loom/target/loom.elf ::/loom.elf

rm -f build/serial_smp.log
/usr/bin/timeout 45 /usr/bin/qemu-system-x86_64 \
  -machine q35 -m 256 -smp 4 \
  -bios /usr/share/ovmf/OVMF.fd \
  -drive file="$IMG",format=raw \
  -display none -serial file:build/serial_smp.log -monitor none \
  > build/qemu_smp.log 2>&1 || true
grep -q 'cpus: 4' build/serial_smp.log && grep -q 'pmm: free pages:' build/serial_smp.log && echo "X64_SMP_PASS" || {
    echo "X64_SMP_FAIL"
    tail -c 600 build/serial_smp.log | cat -v
    exit 1
}
