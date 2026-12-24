// SPDX-License-Identifier: MIT
module core

import os

fn test_scan_limine_requests_lofi() {
	path := '../loom/target/loom.elf'
	if !os.exists(path) {
		return
	}
	data := os.read_file(path) or { assert false }
	mut found := [max_discovered]LimineDiscovered{}
	count := scan_limine_requests(unsafe { &data[0] }, u64(data.len), mut &found)
	assert count == 4
	mut kinds := [u8(0), 0, 0, 0]
	for i in 0 .. count {
		kinds[i] = found[i].kind
	}
	assert req_base_rev in kinds
	assert req_memmap in kinds
	assert req_hhdm in kinds
	assert req_smp in kinds
}

fn test_efi_type_to_limine() {
	assert efi_type_to_limine(7, false) == memmap_usable
	assert efi_type_to_limine(1, false) == memmap_bootloader_reclaimable
	assert efi_type_to_limine(3, false) == memmap_bootloader_reclaimable
	assert efi_type_to_limine(5, false) == memmap_reserved
	assert efi_type_to_limine(5, true) == memmap_reserved_mapped
	assert efi_type_to_limine(9, false) == memmap_acpi_reclaimable
	assert efi_type_to_limine(10, false) == memmap_acpi_nvs
	assert efi_type_to_limine(15, false) == memmap_reserved
}
