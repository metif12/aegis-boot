#!/bin/bash
# SPDX-License-Identifier: MIT
# End-to-end test: signed cmdline + Limine rev 6 responses in authenticated mode.
# Run from Windows after building; this script invokes the V build driver.
set -e
cd /mnt/c/Users/MR/Projects/aegis-boot

VEXE=/mnt/c/Users/MR/v-0.5.2-release/v.exe
# Build probe ELF first so sign.v hashes the current fixture.
"$VEXE" -memory-limit 256M run tools/build.v > /dev/null
"$VEXE" -memory-limit 512M run tools/sign.v \
    --kernel build/limine_probe.elf --out build --version 2 --cmdline "aegis.test=1"
"$VEXE" -memory-limit 512M run tools/build.v --enroll --verified-local

AEGIS_KERNEL=build/limine_probe.elf /usr/bin/bash tools/qemu_x64.sh > build/qemu_rev6.log 2>&1 || true
if grep -q 'CMDLINE:aegis.test=1' build/serial_x64.log && grep -q 'FB_OK' build/serial_x64.log && grep -q 'REV6_OK' build/serial_x64.log; then
    echo "LIMINE_REV6_PASS"
else
    echo "LIMINE_REV6_FAIL"
    tail -c 600 build/serial_x64.log | cat -v
    exit 1
fi
