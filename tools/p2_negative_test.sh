#!/bin/bash
# SPDX-License-Identifier: MIT
# P2 negative tests: tampered manifest and tampered kernel must fail closed.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

if [ ! -f build/aegis.mft ] || [ ! -f "$AEGIS_KERNEL" ]; then
    echo "P2_NEGATIVE_BLOCKED: run tools/sign.v first"
    exit 0
fi

python3 - "$AEGIS_KERNEL" <<'PY'
import sys
from pathlib import Path
mft = Path('build/aegis.mft').read_bytes()
bad = bytearray(mft); bad[48] ^= 0xff
Path('build/aegis.mft.bad').write_bytes(bad)
elf = Path(sys.argv[1]).read_bytes()
bad = bytearray(elf); bad[0x1000] ^= 0xff
Path('build/loom.elf.bad').write_bytes(bad)
PY

echo "=== tampered manifest ==="
AEGIS_MFT=build/aegis.mft.bad bash tools/qemu_x64.sh > build/p2_tamper_mft.log 2>&1 || true
grep -q 'AEGIS FAIL 0000000000000042' build/serial_x64.log && ! grep -q 'pmm: free pages' build/serial_x64.log && echo "P2_TAMPER_MFT_PASS"

echo "=== tampered kernel ==="
AEGIS_KERNEL=build/loom.elf.bad bash tools/qemu_x64.sh > build/p2_tamper_kernel.log 2>&1 || true
grep -q 'AEGIS FAIL 0000000000000044' build/serial_x64.log && ! grep -q 'pmm: free pages' build/serial_x64.log && echo "P2_TAMPER_KERNEL_PASS"
