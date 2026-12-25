#!/bin/bash
# SPDX-License-Identifier: MIT
# Verify the signed graphical menu addon under Secure Boot: GOP framebuffer
# drawing, ConIn selection (default slot 0 = manifest kernel), and measured
# Limine rev 6 handoff to the kernel.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

QEMU=$AEGIS_QEMU_X64
OVMF=$AEGIS_OVMF_CODE4M
VARS_SRC=$AEGIS_OVMF_VARS4M
GUID=11111111-2222-3333-4444-555555555555
PKI=build/pki
mkdir -p "$PKI"

if [ ! -f "$PKI/db.key" ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$PKI/db.key" \
        -out "$PKI/db.crt" -days 365 -subj "/CN=Aegis Test Signing" > /dev/null 2>&1
fi

cp "$VARS_SRC" build/OVMF_VARS.menu.fd
virt-fw-vars -i build/OVMF_VARS.menu.fd \
    --set-pk "$GUID" "$PKI/db.crt" \
    --add-kek "$GUID" "$PKI/db.crt" \
    --add-db  "$GUID" "$PKI/db.crt" \
    --sb -o build/OVMF_VARS.menu.fd > /dev/null

sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/MENU.signed.EFI build/MENU.EFI > /dev/null
sbverify --cert "$PKI/db.crt" build/MENU.signed.EFI > /dev/null

# flags = 4: manifest_flag_allow_addon (kernel path selected by menu)
"$AEGIS_V" -memory-limit 512M run tools/sign.v \
    --kernel build/limine_probe.elf --addon build/MENU.signed.EFI \
    --out build --version 2 --flags 4 --cmdline "aegis.test=1" > /dev/null
"$AEGIS_V" -memory-limit 512M run tools/build.v --enroll --verified-local > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.signed.EFI build/BOOTX64.EFI > /dev/null

rm -f build/disk_menu.img
mformat -i build/disk_menu.img -C -h 64 -s 32 -t 64 ::
mmd -i build/disk_menu.img ::/EFI
mmd -i build/disk_menu.img ::/EFI/BOOT
mmd -i build/disk_menu.img ::/EFI/AEGIS
mmd -i build/disk_menu.img ::/BOOT 2>/dev/null || true
mcopy -i build/disk_menu.img build/BOOTX64.signed.EFI ::/EFI/BOOT/BOOTX64.EFI
mcopy -i build/disk_menu.img build/limine_probe.elf ::/loom.elf
mcopy -i build/disk_menu.img build/aegis.mft ::/BOOT/AEGIS.MFT
mcopy -i build/disk_menu.img build/MENU.signed.EFI ::/EFI/AEGIS/ADDON.EFI

rm -f build/serial_menu.log
"$AEGIS_TIMEOUT" 45 "$QEMU" -machine q35 -m 256 -vga std \
    -drive "file=$OVMF,if=pflash,format=raw,readonly=on" \
    -drive "file=build/OVMF_VARS.menu.fd,if=pflash,format=raw" \
    -drive "file=build/disk_menu.img,format=raw" \
    -display none -serial "file:build/serial_menu.log" -monitor none \
    > build/qemu_menu.log 2>&1 || true

grep -q 'AEGIS AUTH' build/serial_menu.log
grep -q 'MENU OK' build/serial_menu.log
grep -q 'CMDLINE:aegis.test=1' build/serial_menu.log
grep -q 'FB_OK' build/serial_menu.log
grep -q 'REV6_OK' build/serial_menu.log
echo "MENU_ADDON_PASS"
