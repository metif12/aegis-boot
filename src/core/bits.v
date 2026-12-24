// SPDX-License-Identifier: MIT
module core

// Bounded little-endian readers shared between the host test harness and the
// freestanding UEFI target. No allocations, no builtin string/IO calls.
// Return false when [off, off + width) is outside [0, len).

pub fn read_le16(buf &u8, len u64, off u64, out &u16) bool {
	if off > len || len - off < 2 {
		return false
	}
	unsafe {
		*out = u16(buf[off]) | u16(buf[off + 1]) << 8
	}
	return true
}

pub fn read_le32(buf &u8, len u64, off u64, out &u32) bool {
	if off > len || len - off < 4 {
		return false
	}
	unsafe {
		*out = u32(buf[off]) | u32(buf[off + 1]) << 8 | u32(buf[off + 2]) << 16 | u32(buf[off + 3]) << 24
	}
	return true
}

pub fn read_le64(buf &u8, len u64, off u64, out &u64) bool {
	if off > len || len - off < 8 {
		return false
	}
	mut v := u64(0)
	for i := u64(0); i < 8; i++ {
		unsafe {
			v |= u64(buf[off + i]) << (i * 8)
		}
	}
	unsafe {
		*out = v
	}
	return true
}

pub const manifest_magic = u64(0x3154464d41474541) // ASCII "AEGAMFT1" little-endian

pub struct ManifestHeader {
	pub     magic       u64
	pub     version     u32
	pub     flags       u32
	pub     total_len   u64
	pub     min_version u64
	pub     entry_count u32
	pub     reserved    u32
}

// Size of the fixed manifest header in bytes.
pub const manifest_header_size = u64(40)

pub fn parse_manifest_header(buf &u8, len u64, out &ManifestHeader) bool {
	if len < manifest_header_size {
		return false
	}
	if !read_le64(buf, len, 0, &out.magic) || out.magic != manifest_magic {
		return false
	}
	if !read_le32(buf, len, 8, &out.version) {
		return false
	}
	if !read_le32(buf, len, 12, &out.flags) {
		return false
	}
	if !read_le64(buf, len, 16, &out.total_len) || out.total_len > len {
		return false
	}
	if !read_le64(buf, len, 24, &out.min_version) {
		return false
	}
	if !read_le32(buf, len, 32, &out.entry_count) {
		return false
	}
	if !read_le32(buf, len, 36, &out.reserved) {
		return false
	}
	return true
}
