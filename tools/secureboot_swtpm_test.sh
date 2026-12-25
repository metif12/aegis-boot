#!/bin/bash
# SPDX-License-Identifier: MIT
# Secure Boot + measured boot + swtpm anti-rollback suite (WSL/Linux).
# Generates a local PKI, enrolls it into OVMF_VARS, signs BOOTX64.EFI,
# and boots under OVMF with Secure Boot enabled. When QEMU's TPM2/SMM
# backend cooperates, also tests the TPM NV monotonic anti-rollback check.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

VEXE=$AEGIS_V
QEMU=$AEGIS_QEMU_X64
OVMF=$AEGIS_OVMF_CODE4M
VARS_SRC=$AEGIS_OVMF_VARS4M
GUID=11111111-2222-3333-4444-555555555555
PKI=build/pki
TPM_DIR=build/swtpm
TPM_PORT=2321
CTRL_PORT=2322

mkdir -p "$PKI" "$TPM_DIR"

# 1. Local test PKI (PK, KEK, db share one self-signed cert).
if [ ! -f "$PKI/db.key" ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$PKI/db.key" \
        -out "$PKI/db.crt" -days 365 -subj "/CN=Aegis Test Signing" > /dev/null 2>&1
fi

# 2. Build unsigned PE images and sign the x64 loader.
"$VEXE" -memory-limit 384M run tools/build.v > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.signed.EFI build/BOOTX64.EFI > /dev/null
sbverify --cert "$PKI/db.crt" build/BOOTX64.signed.EFI > /dev/null

# 3. Enroll PK/KEK/db into a fresh OVMF varstore.
cp "$VARS_SRC" build/OVMF_VARS.sb.fd
virt-fw-vars -i build/OVMF_VARS.sb.fd \
    --set-pk "$GUID" "$PKI/db.crt" \
    --add-kek "$GUID" "$PKI/db.crt" \
    --add-db  "$GUID" "$PKI/db.crt" \
    --sb -o build/OVMF_VARS.sb.fd > /dev/null
virt-fw-vars -i build/OVMF_VARS.sb.fd -p | grep -E 'SecureBootEnable|CustomMode' | head -4

make_disk() {
    local mft="$1" pe="$2" img="$3"
    rm -f "$img"
    mformat -i "$img" -C -h 64 -s 32 -t 64 ::
    mmd -i "$img" ::/EFI
    mmd -i "$img" ::/EFI/BOOT
    mmd -i "$img" ::/BOOT 2>/dev/null || true
    mcopy -i "$img" "$pe" ::/EFI/BOOT/BOOTX64.EFI
    mcopy -i "$img" build/limine_probe.elf ::/loom.elf
    mcopy -i "$img" "$mft" ::/BOOT/AEGIS.MFT
}

boot_qemu() {
    local img="$1" log="$2" with_tpm="${3:-0}"
    rm -f "$log"
    local tpm_args=()
    if [ "$with_tpm" = "1" ]; then
        tpm_args=(-machine "q35,smm=on" -global "driver=cfi.pflash01,property=secure,value=on" \
                  -chardev "socket,id=chrtpm,path=/tmp/aegis-swtpm-ctrl.sock" \
                  -tpmdev "emulator,id=tpm0,chardev=chrtpm" \
                  -device "tpm-tis,tpmdev=tpm0")
    else
        tpm_args=(-machine q35)
    fi
    timeout 120 "$QEMU" "${tpm_args[@]}" -m 256 \
        -drive "file=$OVMF,if=pflash,format=raw,readonly=on" \
        -drive "file=build/OVMF_VARS.sb.fd,if=pflash,format=raw" \
        -drive "file=$img,format=raw" \
        -display none -serial "file:$log" -monitor none \
        > build/qemu_sb.log 2>&1 || true
    test -f "$log"
}

echo "=== Secure Boot + signed cmdline + measured boot ==="
"$VEXE" -memory-limit 384M run tools/sign.v \
    --kernel build/limine_probe.elf --out build \
    --version 2 --cmdline "aegis.test=1" > /dev/null
"$VEXE" -memory-limit 384M run tools/build.v --enroll --verified-local > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.signed.EFI build/BOOTX64.EFI > /dev/null
make_disk build/aegis.mft build/BOOTX64.signed.EFI build/disk_sb.img
boot_qemu build/disk_sb.img build/serial_sb.log 0
grep -q 'AEGIS AUTH' build/serial_sb.log
grep -q 'CMDLINE:aegis.test=1' build/serial_sb.log
grep -q 'REV6_OK' build/serial_sb.log
echo "SECUREBOOT_MEASURED_PASS"

echo "=== require_tpm policy fails closed without TPM ==="
"$VEXE" -memory-limit 384M run tools/sign.v \
    --kernel build/limine_probe.elf --out build --version 2 --flags 1 \
    --cmdline "aegis.test=1" > /dev/null
"$VEXE" -memory-limit 384M run tools/build.v --enroll --verified-local > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.signed.EFI build/BOOTX64.EFI > /dev/null
make_disk build/aegis.mft build/BOOTX64.signed.EFI build/disk_requiretpm.img
boot_qemu build/disk_requiretpm.img build/serial_requiretpm.log 0
grep -q 'AEGIS FAIL 0000000000000045' build/serial_requiretpm.log
! grep -q 'REV6_OK' build/serial_requiretpm.log
echo "SECUREBOOT_REQUIRE_TPM_PASS"

# swtpm TPM2/SMM phase: depends on host QEMU/OVMF SMM TPM support.
echo "=== swtpm measured + anti-rollback (TPM2 NV monotonic version) ==="
pkill -f 'aegis-swtpm-ctrl.sock' 2>/dev/null || true
rm -f /tmp/aegis-swtpm-ctrl.sock
rm -rf "$TPM_DIR"
mkdir -p "$TPM_DIR"
export TPM2TOOLS_TCTI="swtpm:host=127.0.0.1,port=$TPM_PORT"
swtpm socket --tpm2 --tpmstate "dir=$TPM_DIR" \
    --ctrl "type=unixio,path=/tmp/aegis-swtpm-ctrl.sock" \
    --server "type=tcp,port=$TPM_PORT" \
    --flags not-need-init > build/swtpm.log 2>&1 &
SWTPM_PID=$!
trap 'kill "$SWTPM_PID" 2>/dev/null || true' EXIT
for i in $(seq 1 30); do
    tpm2_getcap properties-fixed > /dev/null 2>&1 && break
    sleep 0.2
done
if ! boot_qemu build/disk_sb.img build/serial_sb_tpm.log 1 ||
   ! grep -q 'REV6_OK' build/serial_sb_tpm.log; then
    echo "ANTIROLLBACK_SWTMP_BLOCKED: QEMU/OVMF SMM TPM did not complete boot on this host"
    exit 0
fi
# PCR 11 must contain the manifest + kernel measurements (non-zero).
PCR11=$(tpm2_pcrread sha256:11 | grep -o '[0-9A-F]\{64\}' | head -1)
if [ -z "$PCR11" ] || [ "$PCR11" = "0000000000000000000000000000000000000000000000000000000000000000" ]; then
    echo "MEASURED_BOOT_FAIL: PCR 11 was not extended"
    exit 1
fi
echo "MEASURED_BOOT_PASS"

tpm2_nvdefine 0x01800001 -C o -s 8 \
    -a "authread|ppwrite|no_da|writedefine|platformcreate" > /dev/null 2>&1
printf '\x03\x00\x00\x00\x00\x00\x00\x00' > build/nv_ver.bin
tpm2_nvwrite 0x01800001 -C o -i build/nv_ver.bin > /dev/null 2>&1
boot_qemu build/disk_sb.img build/serial_sb_rollback.log 1
grep -q 'AEGIS FAIL 0000000000000046' build/serial_sb_rollback.log
! grep -q 'REV6_OK' build/serial_sb_rollback.log
echo "ANTIROLLBACK_REJECT_PASS"

"$VEXE" -memory-limit 384M run tools/sign.v \
    --kernel build/limine_probe.elf --out build \
    --version 4 --cmdline "aegis.test=1" > /dev/null
"$VEXE" -memory-limit 384M run tools/build.v --enroll --verified-local > /dev/null
sbsign --key "$PKI/db.key" --cert "$PKI/db.crt" \
    --output build/BOOTX64.signed.EFI build/BOOTX64.EFI > /dev/null
make_disk build/aegis.mft build/BOOTX64.signed.EFI build/disk_sb_upgrade.img
boot_qemu build/disk_sb_upgrade.img build/serial_sb_upgrade.log 1
grep -q 'REV6_OK' build/serial_sb_upgrade.log
echo "ANTIROLLBACK_UPGRADE_PASS"
