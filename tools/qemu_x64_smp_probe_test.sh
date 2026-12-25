#!/bin/bash
# Verify x86_64 APs actually enter the kernel Limine AP handler (not just MADT discovery).
set -e
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"
IMG=build/disk_smp_probe.img
rm -f "$IMG"
mformat -i "$IMG" -C -h 64 -s 32 -t 64 ::
mmd -i "$IMG" ::/EFI
mmd -i "$IMG" ::/EFI/BOOT
mcopy -i "$IMG" build/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
mcopy -i "$IMG" build/smp_probe.elf ::/loom.elf
rm -f build/serial_smp_probe.log
"$AEGIS_TIMEOUT" 120 "$AEGIS_QEMU_X64" -machine q35 -m 256 -smp 4 \
  -bios "$AEGIS_OVMF" -drive "file=$IMG",format=raw \
  -display none -serial file:build/serial_smp_probe.log -monitor none \
  > build/qemu_smp_probe.log 2>&1 || true
if grep -q 'SMP_OK' build/serial_smp_probe.log &&
   ! grep -q 'SMP_FAIL' build/serial_smp_probe.log; then
    echo "X64_AP_SMP_PASS"
else
    echo "X64_AP_SMP_FAIL"
    tail -c 400 build/serial_smp_probe.log | cat -v
    exit 1
fi
