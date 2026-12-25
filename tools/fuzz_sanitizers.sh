#!/bin/bash
# SPDX-License-Identifier: MIT
# Compile V-generated core parsers + deterministic fuzz driver with
# AddressSanitizer and UndefinedBehaviorSanitizer; any memory or UB error
# aborts the run with a nonzero exit code.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$AEGIS_ROOT"

"$AEGIS_V" -d aegis_fuzz_harness -shared -no-builtin -no-closures -enable-globals \
    -os vinix -target-libc-headers -nofloat -gc none -manualfree \
    -o build/fuzz_entry.c src/fuzz_entry.v

clang -std=c11 -O1 -g -include tools/fuzz_rt.h -fsanitize=address,undefined \
    -fno-sanitize-recover=all -fno-omit-frame-pointer \
    -Wno-unused-function -Wno-unused-variable -Wno-unused-but-set-variable \
    build/fuzz_entry.c tools/fuzz_rt.c tools/fuzz_driver.c -o build/fuzz_san -lm

# V's -manualfree runtime intentionally does not free parser temporaries.
ASAN_OPTIONS=detect_leaks=0 build/fuzz_san | grep -q 'ASAN_UBSAN_FUZZ_PASS' && echo "ASAN_UBSAN_FUZZ_PASS"
