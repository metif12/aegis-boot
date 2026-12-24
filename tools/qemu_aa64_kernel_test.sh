#!/bin/bash
# SPDX-License-Identifier: MIT
# Boot the AArch64 Limine fixture kernel through BOOTAA64.EFI and verify 'K'.
set -e
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"
AEGIS_KERNEL=build/a64_kernel.elf bash tools/qemu_aa64.sh > build/qemu_aa64_fixture.log 2>&1 || true
if grep -q 'AEGIS HANDOFF' build/qemu_aa64.log && grep -q 'K' build/qemu_aa64.log; then
    echo "AA64_HANDOFF_PASS"
else
    echo "AA64_HANDOFF_FAIL"
    tail -c 600 build/qemu_aa64.log | cat -v
    exit 1
fi
