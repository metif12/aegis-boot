// SPDX-License-Identifier: MIT
module core

// Limine boot protocol IDs and response layouts (limine-protocol PROTOCOL.md).
pub const common_magic0 = u64(0xc7b1dd30df4c8b88)
pub const common_magic1 = u64(0x0a82e883a194f07b)

pub const base_rev_magic0 = u64(0xf9562b2d5c95a6c8)
pub const base_rev_magic1 = u64(0x6a7b384944536bdc)

pub const start_marker0 = u64(0xf6b8f4b39de7d1ae)
pub const start_marker1 = u64(0xfab91a6940fcb9cf)
pub const start_marker2 = u64(0x785c6ed015d3e316)
pub const start_marker3 = u64(0x181e920a7852b9d9)
pub const end_marker0 = u64(0xadc0e0531bb10d03)
pub const end_marker1 = u64(0x9572709f31764c62)

pub const req_base_rev = u8(1)
pub const req_memmap = u8(2)
pub const req_hhdm = u8(3)
pub const req_smp = u8(4)
pub const req_bootloader_info = u8(5)
pub const req_cmdline = u8(6)
pub const req_firmware_type = u8(7)
pub const req_stack_size = u8(8)
pub const req_kernel_file = u8(9)
pub const req_executable_address = u8(10)
pub const req_efi_system_table = u8(11)
pub const req_performance = u8(12)
pub const req_entropy = u8(13)
pub const req_date_at_boot = u8(14)
pub const req_keep_iommu = u8(15)
pub const req_framebuffer = u8(16)
pub const req_entry_point = u8(17)
pub const req_module = u8(18)
pub const req_rsdp = u8(19)
pub const req_smbios = u8(20)
pub const req_efi_memmap = u8(21)
pub const req_paging_mode = u8(22)
pub const req_dtb = u8(23)

pub const max_discovered = 64

pub struct LimineDiscovered {
	pub     kind u8
	pub     off  u64 // byte offset in the ELF file image
}

pub fn request_kind(id2 u64, id3 u64) u8 {
	if id2 == 0x67cf3d9d378a806f && id3 == 0xe304acdfc50c3c62 {
		return req_memmap
	}
	if id2 == 0x48dcf1cb8ad2b852 && id3 == 0x63984e959a98244b {
		return req_hhdm
	}
	if id2 == 0x95a67b819a1b857e && id3 == 0xa0b61b723b6a73e0 {
		return req_smp
	}
	if id2 == 0xf55038d8e2a1202f && id3 == 0x279426fcf5f59740 {
		return req_bootloader_info
	}
	if id2 == 0x4b161536e598651e && id3 == 0xb390ad4a2f1f303a {
		return req_cmdline
	}
	if id2 == 0x8c2f75d90bef28a8 && id3 == 0x7045a4688eac00c3 {
		return req_firmware_type
	}
	if id2 == 0x224ef0460a8e8926 && id3 == 0xe1cb0fc25f46ea3d {
		return req_stack_size
	}
	if id2 == 0xad97e90e83f1ed67 && id3 == 0x31eb5d1c5ff23b69 {
		return req_kernel_file
	}
	if id2 == 0x71ba76863cc55f63 && id3 == 0xb2644a48c516a487 {
		return req_executable_address
	}
	if id2 == 0x5ceba5163eaaf6d6 && id3 == 0x0a6981610cf65fcc {
		return req_efi_system_table
	}
	if id2 == 0x6b50ad9bf36d13ad && id3 == 0xdc4c7e88fc759e17 {
		return req_performance
	}
	if id2 == 0x65ea80255d5682c5 && id3 == 0x9117240723f493eb {
		return req_entropy
	}
	if id2 == 0x502746e184c088aa && id3 == 0xfbc5ec83e6327893 {
		return req_date_at_boot
	}
	if id2 == 0x8ebaabe51f490179 && id3 == 0x2aa86a59ffb4ab0f {
		return req_keep_iommu
	}
	if id2 == 0x9d5827dcd881dd75 && id3 == 0xa3148604f6fab11b {
		return req_framebuffer
	}
	if id2 == 0x13d86c035a1cd3e1 && id3 == 0x2b0caa89d8f3026a {
		return req_entry_point
	}
	if id2 == 0x3e7e279702be32af && id3 == 0xca1c4f3bd1280cee {
		return req_module
	}
	if id2 == 0xc5e77b6b397e7b43 && id3 == 0x27637845accdcf3c {
		return req_rsdp
	}
	if id2 == 0x9e9046f11e095391 && id3 == 0xaa4a520fefbde5ee {
		return req_smbios
	}
	if id2 == 0x7df62a431d6872d5 && id3 == 0xa4fcdfb3e57306c8 {
		return req_efi_memmap
	}
	if id2 == 0x95c1a0edab0944cb && id3 == 0xa4e5cb3842f7488a {
		return req_paging_mode
	}
	if id2 == 0xb40ddb48fb54bac7 && id3 == 0x545081493f81ffb7 {
		return req_dtb
	}
	return 0
}

// Scan an ELF image's delimited Limine requests section. Returns count of
// discovered tags, or -1 if the array would overflow.
pub fn scan_limine_requests(buf &u8, len u64, mut out &[max_discovered]LimineDiscovered) int {
	mut start := u64(0)
	mut end := len & ~u64(7)
	for off := u64(0); off + 32 <= len; off += 8 {
		mut w0 := u64(0)
		mut w1 := u64(0)
		mut w2 := u64(0)
		mut w3 := u64(0)
		read_le64(buf, len, off, &w0)
		read_le64(buf, len, off + 8, &w1)
		read_le64(buf, len, off + 16, &w2)
		read_le64(buf, len, off + 24, &w3)
		if w0 == start_marker0 && w1 == start_marker1 && w2 == start_marker2 && w3 == start_marker3 {
			start = off + 32
		}
		if w0 == end_marker0 && w1 == end_marker1 {
			end = off
			break
		}
	}
	mut count := 0
	if start >= end {
		return 0
	}
	for off := start; off + 32 <= end; off += 8 {
		mut w0 := u64(0)
		mut w1 := u64(0)
		mut w2 := u64(0)
		mut w3 := u64(0)
		read_le64(buf, len, off, &w0)
		read_le64(buf, len, off + 8, &w1)
		read_le64(buf, len, off + 16, &w2)
		read_le64(buf, len, off + 24, &w3)
		if w0 == base_rev_magic0 && w1 == base_rev_magic1 {
			if count >= max_discovered {
				return -1
			}
			out[count] = LimineDiscovered{ kind: req_base_rev, off: off }
			count++
			continue
		}
		if w0 == common_magic0 && w1 == common_magic1 {
			kind := request_kind(w2, w3)
			if kind != 0 {
				if count >= max_discovered {
					return -1
				}
				out[count] = LimineDiscovered{ kind: kind, off: off }
				count++
			}
		}
	}
	return count
}

// Limine memory map entry type conversion from EFI memory types.
pub const memmap_usable = u64(0)
pub const memmap_reserved = u64(1)
pub const memmap_acpi_reclaimable = u64(2)
pub const memmap_acpi_nvs = u64(3)
pub const memmap_bad_memory = u64(4)
pub const memmap_bootloader_reclaimable = u64(5)
pub const memmap_executable_and_modules = u64(6)
pub const memmap_framebuffer = u64(7)
pub const memmap_reserved_mapped = u64(8)

pub fn efi_type_to_limine(efi_type u32, hhdm_rev5 bool) u64 {
	if efi_type == 1 || efi_type == 2 || efi_type == 3 || efi_type == 4 {
		return memmap_bootloader_reclaimable
	}
	if efi_type == 5 || efi_type == 6 {
		if hhdm_rev5 {
			return memmap_reserved_mapped
		}
		return memmap_reserved
	}
	if efi_type == 7 {
		return memmap_usable
	}
	if efi_type == 8 {
		return memmap_bad_memory
	}
	if efi_type == 9 {
		return memmap_acpi_reclaimable
	}
	if efi_type == 10 {
		return memmap_acpi_nvs
	}
	return memmap_reserved
}
