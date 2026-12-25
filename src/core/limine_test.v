// SPDX-License-Identifier: MIT
module core

import os

fn test_scan_limine_requests_lofi() {
	path := if os.exists('loom/target/loom.elf') {
		'loom/target/loom.elf'
	} else {
		'../loom/target/loom.elf'
	}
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

fn test_request_kind_ids() {
	assert request_kind(0x67cf3d9d378a806f, 0xe304acdfc50c3c62) == req_memmap
	assert request_kind(0x4b161536e598651e, 0xb390ad4a2f1f303a) == req_cmdline
	assert request_kind(0x5ceba5163eaaf6d6, 0x0a6981610cf65fcc) == req_efi_system_table
	assert request_kind(0x7df62a431d6872d5, 0xa4fcdfb3e57306c8) == req_efi_memmap
	assert request_kind(0x13d86c035a1cd3e1, 0x2b0caa89d8f3026a) == req_entry_point
	assert request_kind(0x224ef0460a8e8926, 0xe1cb0fc25f46ea3d) == req_stack_size
	assert request_kind(0xc5e77b6b397e7b43, 0x27637845accdcf3c) == req_rsdp
	assert request_kind(0x9e9046f11e095391, 0xaa4a520fefbde5ee) == req_smbios
	assert request_kind(0x95c1a0edab0944cb, 0xa4e5cb3842f7488a) == req_paging_mode
	assert request_kind(0xb40ddb48fb54bac7, 0x545081493f81ffb7) == req_dtb
	assert request_kind(0xdeadbeef, 0xdeadbeef) == 0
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
