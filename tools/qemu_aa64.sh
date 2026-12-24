#!/bin/bash
# SPDX-License-Identifier: MIT
# Boot BOOTAA64.EFI under EDK2 aarch64 (Windows QEMU) and verify the P0 banner.
set -e
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

IMG=build/disk_aa64.img
rm -f "$IMG"
mformat -i "$IMG" -C -h 64 -s 32 -t 64 ::
mmd -i "$IMG" ::/EFI
mmd -i "$IMG" ::/EFI/BOOT
mcopy -i "$IMG" build/BOOTAA64.EFI ::/EFI/BOOT/BOOTAA64.EFI
KERNEL_SRC=$AEGIS_KERNEL
MFT_SRC=$AEGIS_MFT
if [ -f "$KERNEL_SRC" ]; then
    mcopy -i "$IMG" "$KERNEL_SRC" ::/loom.elf
fi
if [ -f "$MFT_SRC" ]; then
    mmd -i "$IMG" ::/BOOT 2>/dev/null || true
    mcopy -i "$IMG" "$MFT_SRC" ::/BOOT/AEGIS.MFT
fi

SMP=${AEGIS_AA64_SMP:-4}
if command -v wslpath > /dev/null 2>&1; then
    QEMU=$AEGIS_QEMU_AA64
    BIOS=$AEGIS_AAVMF
    "$AEGIS_TIMEOUT" 25 "$QEMU" \
      -machine virt -m 256 -smp "$SMP" -cpu cortex-a57 \
      -bios "$(wslpath -w "$BIOS")" \
      -drive "file=$(wslpath -w "$(realpath "$IMG")")",format=raw \
      -nographic -monitor none \
      > build/qemu_aa64.log 2>&1 || true
else
    "$AEGIS_TIMEOUT" 25 "$AEGIS_QEMU_AA64" \
      -machine virt -m 256 -smp "$SMP" -cpu cortex-a57 \
      -bios "$AEGIS_AAVMF" \
      -drive "file=$IMG",format=raw \
      -nographic -monitor none \
      > build/qemu_aa64.log 2>&1 || true
fi

echo "--- log size: $(wc -c < build/qemu_aa64.log) ---"
cat -v build/qemu_aa64.log | tail -20
grep -q 'AEGIS P1 START' build/qemu_aa64.log && echo "AA64_LOADER_STARTED"
