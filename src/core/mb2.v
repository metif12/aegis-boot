// SPDX-License-Identifier: MIT
// Bounded Multiboot2 header check and MBI2 tag builders (developer-mode path).
// No allocations; the caller owns the output buffer.
module core

pub const mb2_magic = u32(0xe85250d6)
pub const mb2_arch_i386 = u32(0)
pub const mb2_arch_x86_64 = u32(4)

pub const mb2_tag_cmdline = u32(1)
pub const mb2_tag_bootloader_name = u32(2)
pub const mb2_tag_mmap = u32(6)
pub const mb2_tag_end = u32(0)

pub const mb2_mem_available = u32(1)
pub const mb2_mem_acpi_reclaimable = u32(2)
pub const mb2_mem_acpi_nvs = u32(3)
pub const mb2_mem_bad = u32(4)
pub const mb2_mem_reserved = u32(5)

pub fn read_le32_at(buf &u8, len u64, off u64, out &u32) bool {
	if off + 4 > len {
		return false
	}
	mut v := u32(0)
	for i := u64(0); i < 4; i++ {
		unsafe {
			v |= u32(buf[off + i]) << (u32(i) * 8)
		}
	}
	unsafe {
		*out = v
	}
	return true
}

// Locate a valid Multiboot2 header in the first 32 KiB of a kernel image.
// Header: magic(u32), arch(u32: 0 or 4), length(u32), checksum(u32) where
// magic + arch + length + checksum == 0 (mod 2^32).
pub fn has_mb2_header(buf &u8, len u64) bool {
	mut limit := len
	if limit > 32768 {
		limit = 32768
	}
	for off := u64(0); off + 16 <= limit; off += 8 {
		mut magic := u32(0)
		mut arch := u32(0)
		mut hlen := u32(0)
		mut csum := u32(0)
		read_le32_at(buf, limit, off, &magic)
		read_le32_at(buf, limit, off + 4, &arch)
		read_le32_at(buf, limit, off + 8, &hlen)
		read_le32_at(buf, limit, off + 12, &csum)
		if magic == mb2_magic && (arch == mb2_arch_i386 || arch == mb2_arch_x86_64)
			&& hlen >= 16 && u64(off) + u64(hlen) <= limit
			&& magic + arch + hlen + csum == 0 {
			return true
		}
	}
	return false
}

pub fn mb2_align8(v u64) u64 {
	return (v + 7) & ~u64(7)
}

pub fn mb2_write32(buf &u8, cap u64, off u64, v u32) bool {
	if off + 4 > cap {
		return false
	}
	for i := u64(0); i < 4; i++ {
		unsafe {
			buf[off + i] = u8(v >> (u32(i) * 8))
		}
	}
	return true
}

pub fn mb2_write64(buf &u8, cap u64, off u64, v u64) bool {
	if off + 8 > cap {
		return false
	}
	for i := u64(0); i < 8; i++ {
		unsafe {
			buf[off + i] = u8(v >> (u64(i) * 8))
		}
	}
	return true
}

pub fn mb2_tag_header(buf &u8, cap u64, off u64, tag u32, size u32) bool {
	return mb2_write32(buf, cap, off, tag) && mb2_write32(buf, cap, off + 4, size)
}
