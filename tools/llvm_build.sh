#!/bin/bash
# SPDX-License-Identifier: MIT
# Compile V-generated C + freestanding UEFI shim into BOOTX64.EFI and BOOTAA64.EFI.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

CFLAGS="-std=c11 -O2 -ffreestanding -fno-builtin -fno-stack-protector -nostdlibinc \
-include src/efi/v_runtime.h \
-isystem src/efi/include -fno-strict-aliasing -fwrapv -ffunction-sections -fdata-sections \
-Wall -Wextra -Wno-unused-function -Wno-unused-parameter \
-Wno-incompatible-pointer-types-discards-qualifiers"

build_one() {
    local arch="$1" triple="$2" machine="$3" out="$4"
    clang -target "$triple" $CFLAGS -c "build/aegis_${arch}.c" -o "build/aegis_${arch}.o"
    clang -target "$triple" $CFLAGS -c src/efi/entry.c -o "build/entry_${arch}.o"
    local objs="build/entry_${arch}.o build/aegis_${arch}.o"
    if [ "$arch" = "x64" ]; then
        clang -target "$triple" -c src/efi/ap_trampoline.S -o build/ap_trampoline_x64.o
        objs="$objs build/ap_trampoline_x64.o"
    else
        clang -target "$triple" -c src/efi/ap_trampoline_a64.S -o build/ap_trampoline_aa64.o
        objs="$objs build/ap_trampoline_aa64.o"
    fi
    lld-link -flavor link /subsystem:efi_application /entry:EfiMain /opt:ref \
        "/machine:${machine}" "/out:build/${out}" $objs
}

build_one x64 x86_64-pc-windows-msvc x64 BOOTX64.EFI
build_one aa64 aarch64-pc-windows-msvc arm64 BOOTAA64.EFI

# Test-only chainload target (not shipped in production ESP images).
clang -target x86_64-pc-windows-msvc $CFLAGS -c tests/chain_target.c -o build/chain_target_x64.o
lld-link -flavor link /subsystem:efi_application /entry:EfiMain /opt:ref \
    /machine:x64 /out:build/CHAIN.EFI build/chain_target_x64.o

# Test-only signed addon PE (verified by manifest digest + firmware LoadImage).
clang -target x86_64-pc-windows-msvc $CFLAGS -c tests/addon.c -o build/addon_x64.o
lld-link -flavor link /subsystem:efi_application /entry:EfiMain /opt:ref \
    /machine:x64 /out:build/ADDON.EFI build/addon_x64.o

# Signed graphical menu addon (first UX consumer of the addon ABI).
clang -target x86_64-pc-windows-msvc $CFLAGS -c tests/menu_addon.c -o build/menu_addon_x64.o
lld-link -flavor link /subsystem:efi_application /entry:EfiMain /opt:ref \
    /machine:x64 /out:build/MENU.EFI build/menu_addon_x64.o

# Minimal AArch64 Limine fixture kernel for handoff validation.
clang -target aarch64-none-elf -ffreestanding -nostdlib -c tests/aarch64_kernel.S \
    -o build/a64_kernel.o
ld.lld -T tests/aarch64_kernel.ld -o build/a64_kernel.elf build/a64_kernel.o

# x86_64 Limine rev 6 response probe kernel.
clang -target x86_64-none-elf -ffreestanding -nostdlib -c tests/limine_rev6_probe.S \
    -o build/limine_probe.o
ld.lld -T tests/limine_probe.ld -o build/limine_probe.elf build/limine_probe.o

# Developer-mode Multiboot2 fixture kernel.
clang -target x86_64-none-elf -ffreestanding -nostdlib -c tests/mb2_kernel.S \
    -o build/mb2_kernel.o
ld.lld -T tests/mb2_kernel.ld -o build/mb2_kernel.elf build/mb2_kernel.o

clang -target x86_64-none-elf -ffreestanding -nostdlib -c tests/smp_probe.S -o build/smp_probe.o
ld.lld -T tests/limine_probe.ld -o build/smp_probe.elf build/smp_probe.o

# Limine SMP AP wake probe.


for out in BOOTX64.EFI BOOTAA64.EFI; do
    echo "=== $out ==="
    ls -l "build/$out"
    sha256sum "build/$out"
    # PE Optional Header Subsystem must be 10 (IMAGE_SUBSYSTEM_EFI_APPLICATION)
    subsystem=$(llvm-readobj --file-headers "build/$out" | awk '/Subsystem:/ {print $2; exit}')
    echo "Subsystem=$subsystem"
    test "$subsystem" = "IMAGE_SUBSYSTEM_EFI_APPLICATION"
    if llvm-nm "build/$out" 2>/dev/null | grep -E 'GC_|boehm|malloc|free|printf|fprintf|fflush'; then
        echo "ERROR: forbidden hosted symbol in $out" >&2
        exit 1
    fi
done
