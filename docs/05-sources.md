# Primary sources

## Limine and protocols
- Limine README: https://raw.githubusercontent.com/limine-bootloader/limine/trunk/README.md
- Limine boot protocol specification: https://raw.githubusercontent.com/Limine-Bootloader/limine-protocol/trunk/PROTOCOL.md
- Limine FAQ (filesystem/Secure Boot philosophy): https://raw.githubusercontent.com/Limine-Bootloader/Limine/trunk/FAQ.md
- UAPI.1 Boot Loader Specification: https://uapi-group.org/specifications/specs/boot_loader_specification/
- UAPI.5 Unified Kernel Images: https://uapi-group.org/specifications/specs/unified_kernel_image/
- UAPI.7 Linux TPM PCR Registry: https://uapi-group.org/specifications/specs/linux_tpm_pcr_registry/
- systemd-boot man page: https://raw.githubusercontent.com/systemd/systemd/main/man/systemd-boot.xml
- systemd UEFI Security Posture: https://raw.githubusercontent.com/systemd/systemd/main/src/boot/UEFI_SECURITY.md

## Other bootloaders
- GRUB Security manual: https://www.gnu.org/software/grub/manual/grub/html_node/Security.html
- GRUB Hardening manual: https://www.gnu.org/software/grub/manual/grub/html_node/Hardening.html
- Das U-Boot README: https://raw.githubusercontent.com/u-boot/u-boot/master/README
- OpenCorePkg README: https://raw.githubusercontent.com/acidanthera/OpenCorePkg/master/README.md
- Rust `bootloader` README: https://raw.githubusercontent.com/phil-opp/bootloader/master/README.md
- rEFInd "Keeping rEFInd Booting" (boot coups, fallback.efi): https://www.rodsbooks.com/refind/bootcoup.html
- Android Verified Boot: https://source.android.com/docs/security/features/verifiedboot/verified-boot

## Security advisories and firmware research
- CVE-2020-10713 (GRUB Boot Hole): https://cveawg.mitre.org/api/cve/CVE-2020-10713
- CVE-2022-2601 (GRUB PF2 font overflow): https://cveawg.mitre.org/api/cve/CVE-2022-2601
- Heads project / LinuxBoot / 2025–2026 firmware talks: https://osresearch.net/

## Local workspace references
- `../loom/README.md` and `../loom/kernel/kernel.v` — Loom's Limine rev 2 handoff and freestanding V build flags
- `../vinix/apple-boot/README.md`, `compile-v.py`, `apple-boot.ld` — proven V bootloader for iBoot
- `../vinix/tools/verified-boot/README.md` — enrolled config hash, PE signature integration, QEMU swtpm runtime test pattern
- `../v/vlib/v/help/build/build-c.txt` — V `-freestanding`, `-target-libc-headers`, `-no-preludes` flags
