# P4: ASan/UBSan parser fuzzing (2026-12-25)

`src/fuzz_entry.v` exports all bounded core parsers (manifest, ELF64, Limine
requests, ACPI MADT APIC/GICC, BLS counter, Multiboot2 header, SHA-256) behind
`$if aegis_fuzz_harness`, so it is absent from UEFI PE builds.

`tools/fuzz_sanitizers.sh` generates C from that file with the pinned V
compiler, compiles it with `clang -fsanitize=address,undefined
-fno-sanitize-recover=all` plus `tools/fuzz_rt.c` (minimal V runtime helpers)
and `tools/fuzz_driver.c`, and runs 5000 deterministic structured/mutated
inputs. `ASAN_OPTIONS=detect_leaks=0` is set because V's `-manualfree`
runtime intentionally does not free parser temporaries. Result:
`ASAN_UBSAN_FUZZ_PASS` on both Linux CI and local WSL dry-runs.
