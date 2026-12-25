#!/bin/bash
# SPDX-License-Identifier: MIT
# Verify Aegis's own Secure Boot / SetupMode policy check (not only OVMF
# Authenticode): an enrolled PE built WITHOUT --verified-local must fail
# closed with 0x40 when Secure Boot is off, and authenticate when it is on.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

QEMU=$AEGIS_QEMU_X64
OVMF=$AEGIS_OVMF
OVMF_SB=$AEGIS_OVMF_CODE4M
VARS_SRC=$AEGIS_OVMF_VARS4M
GUID=11111111-2222-3333-4444-555555555555
PKI=build/pki
mkdir -p "$PKI"

if [ ! -f "$PKI/db.key" ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$PKI/db.key" \
        -out "$PKI/db.crt" -days 365 -subj "/CN=Aegis Test Signing" > /dev/null 2>&1
fi

# Enroll WITHOUT --verified-local so the Secure Boot variable check is active.
"$AEGIS_V" -memory-limit 384M run tools/sign.v \
    --kernel build/limine_probe.elf --out build --version 2 --cmdline "aegis.test=1" > /dev/null
"$AEGIS_V" -memory-limit 384M run tools/build.v --enroll > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.policy.EFI build/BOOTX64.EFI > /dev/null

cp "$VARS_SRC" build/OVMF_VARS.policy.fd
virt-fw-vars -i build/OVMF_VARS.policy.fd \
    --set-pk "$GUID" "$PKI/db.crt" \
    --add-kek "$GUID" "$PKI/db.crt" \
    --add-db  "$GUID" "$PKI/db.crt" \
    --sb -o build/OVMF_VARS.policy.fd > /dev/null

make_disk() {
    local img="$1"
    rm -f "$img"
    mformat -i "$img" -C -h 64 -s 32 -t 64 ::
    mmd -i "$img" ::/EFI
    mmd -i "$img" ::/EFI/BOOT
    mmd -i "$img" ::/BOOT 2>/dev/null || true
    mcopy -i "$img" build/BOOTX64.policy.EFI ::/EFI/BOOT/BOOTX64.EFI
    mcopy -i "$img" build/limine_probe.elf ::/loom.elf
    mcopy -i "$img" build/aegis.mft ::/BOOT/AEGIS.MFT
}

boot_qemu() {
    local bios="$1" img="$2" log="$3" with_vars="${4:-0}"
    rm -f "$log"
    local extra=()
    if [ "$with_vars" = "1" ]; then
        extra=(-drive "file=build/OVMF_VARS.policy.fd,if=pflash,format=raw")
    fi
    "$AEGIS_TIMEOUT" 45 "$QEMU" -machine q35 -m 256 -vga std \
        -drive "file=$bios,if=pflash,format=raw,readonly=on" \
        "${extra[@]}" -drive "file=$img,format=raw" \
        -display none -serial "file:$log" -monitor none \
        > build/qemu_policy.log 2>&1 || true
    test -f "$log"
}

echo "=== Secure Boot disabled: fail closed with 0x40 ==="
make_disk build/disk_policy_off.img
boot_qemu "$OVMF" build/disk_policy_off.img build/serial_policy_off.log 0
grep -q 'AEGIS FAIL 0000000000000040' build/serial_policy_off.log
! grep -q 'AEGIS AUTH' build/serial_policy_off.log

echo "=== Secure Boot enabled: authenticate ==="
make_disk build/disk_policy_on.img
boot_qemu "$OVMF_SB" build/disk_policy_on.img build/serial_policy_on.log 1
grep -q 'AEGIS AUTH' build/serial_policy_on.log
grep -q 'CMDLINE:aegis.test=1' build/serial_policy_on.log
grep -q 'REV6_OK' build/serial_policy_on.log
echo "SECUREBOOT_POLICY_PASS"
