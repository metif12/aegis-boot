#!/bin/bash
# SPDX-License-Identifier: MIT
# Shared tool paths with local WSL defaults; every value can be overridden
# so the same scripts run unmodified on Windows/WSL and Linux CI runners.
AEGIS_ROOT=${AEGIS_ROOT:-$(cd "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/.." && pwd)}
if command -v wslpath > /dev/null 2>&1; then
    AEGIS_V=${AEGIS_V:-/mnt/c/Users/MR/v-0.5.2-release/v.exe}
else
    AEGIS_V=${AEGIS_V:-$(command -v v || echo v)}
fi
AEGIS_TIMEOUT=${AEGIS_TIMEOUT:-$(command -v timeout || echo /usr/bin/timeout)}
AEGIS_QEMU_X64=${AEGIS_QEMU_X64:-/usr/bin/qemu-system-x86_64}
AEGIS_QEMU_AA64=${AEGIS_QEMU_AA64:-/mnt/c/Users/MR/scoop/apps/qemu/current/qemu-system-aarch64.exe}
AEGIS_AAVMF=${AEGIS_AAVMF:-/mnt/c/Users/MR/scoop/apps/qemu/current/share/edk2-aarch64-code.fd}
AEGIS_OVMF=${AEGIS_OVMF:-/usr/share/ovmf/OVMF.fd}
AEGIS_OVMF_CODE4M=${AEGIS_OVMF_CODE4M:-/usr/share/OVMF/OVMF_CODE_4M.secboot.fd}
AEGIS_OVMF_VARS4M=${AEGIS_OVMF_VARS4M:-/usr/share/OVMF/OVMF_VARS_4M.fd}
AEGIS_KERNEL=${AEGIS_KERNEL:-../loom/target/loom.elf}
AEGIS_MFT=${AEGIS_MFT:-build/aegis.mft}
