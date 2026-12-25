#!/bin/bash
# SPDX-License-Identifier: MIT
# Verify the signed addon ABI under Secure Boot: manifest-pinned addon digest,
# firmware Authenticode verification via LoadImage, narrow API selection of a
# signed chainload target, and fail-closed rejection of a tampered addon PE.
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

cp "$VARS_SRC" build/OVMF_VARS.addon.fd
virt-fw-vars -i build/OVMF_VARS.addon.fd \
    --set-pk "$GUID" "$PKI/db.crt" \
    --add-kek "$GUID" "$PKI/db.crt" \
    --add-db  "$GUID" "$PKI/db.crt" \
    --sb -o build/OVMF_VARS.addon.fd > /dev/null

sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/ADDON.signed.EFI build/ADDON.EFI > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/CHAIN.signed.EFI build/CHAIN.EFI > /dev/null
sbverify --cert "$PKI/db.crt" build/ADDON.signed.EFI > /dev/null

# flags = 6: manifest_flag_allow_chainload | manifest_flag_allow_addon
"$AEGIS_V" -memory-limit 512M run tools/sign.v \
    --kernel build/limine_probe.elf --addon build/ADDON.signed.EFI \
    --out build --version 2 --flags 6 --cmdline "aegis.test=1" > /dev/null
"$AEGIS_V" -memory-limit 512M run tools/build.v --enroll --verified-local > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.signed.EFI build/BOOTX64.EFI > /dev/null

make_disk() {
    local addon="$1" img="$2"
    rm -f "$img"
    mformat -i "$img" -C -h 64 -s 32 -t 64 ::
    mmd -i "$img" ::/EFI
    mmd -i "$img" ::/EFI/BOOT
    mmd -i "$img" ::/EFI/AEGIS
    mmd -i "$img" ::/BOOT 2>/dev/null || true
    mcopy -i "$img" build/BOOTX64.signed.EFI ::/EFI/BOOT/BOOTX64.EFI
    mcopy -i "$img" build/limine_probe.elf ::/loom.elf
    mcopy -i "$img" build/aegis.mft ::/BOOT/AEGIS.MFT
    mcopy -i "$img" "$addon" ::/EFI/AEGIS/ADDON.EFI
    mcopy -i "$img" build/CHAIN.signed.EFI ::/EFI/AEGIS/CHAIN.EFI
}

boot_qemu() {
    local img="$1" log="$2"
    rm -f "$log"
    "$AEGIS_TIMEOUT" 45 "$QEMU" -machine q35 -m 256 \
        -drive "file=$OVMF,if=pflash,format=raw,readonly=on" \
        -drive "file=build/OVMF_VARS.addon.fd,if=pflash,format=raw" \
        -drive "file=$img,format=raw" \
        -display none -serial "file:$log" -monitor none \
        > build/qemu_addon.log 2>&1 || true
    test -f "$log"
}

echo "=== signed addon + Secure Boot chainload ==="
make_disk build/ADDON.signed.EFI build/disk_addon.img
boot_qemu build/disk_addon.img build/serial_addon.log
grep -q 'AEGIS AUTH' build/serial_addon.log
grep -q 'ADDON OK' build/serial_addon.log
grep -q 'CHAINLOAD OK' build/serial_addon.log
echo "SIGNED_ADDON_PASS"

echo "=== tampered addon rejected ==="
cp build/ADDON.signed.EFI build/ADDON.bad.EFI
python3 - <<'PY'
from pathlib import Path
p = Path('build/ADDON.bad.EFI')
b = bytearray(p.read_bytes())
b[0x180] ^= 0xff
p.write_bytes(b)
PY
make_disk build/ADDON.bad.EFI build/disk_addon_bad.img
boot_qemu build/disk_addon_bad.img build/serial_addon_bad.log
grep -q 'AEGIS FAIL 0000000000000049' build/serial_addon_bad.log
! grep -q 'CHAINLOAD OK' build/serial_addon_bad.log
echo "SIGNED_ADDON_TAMPER_PASS"
