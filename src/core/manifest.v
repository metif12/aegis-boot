// SPDX-License-Identifier: MIT
module core

// Canonical fixed-layout authenticated boot manifest (96 bytes, little-endian).
// No text grammar, no variable-length fields, no allocations.
pub const manifest_size = u64(96)
pub const manifest_version = u32(1)
pub const max_cmdline_len = u32(4096)

pub const manifest_flag_require_tpm = u32(1 << 0)
pub const manifest_flag_allow_chainload = u32(1 << 1)
pub const manifest_flag_allow_addon = u32(1 << 2)
pub const addon_digest_size = u64(32)

pub struct Manifest {
	pub     version      u32
	pub     flags        u32
	pub     total_len    u64
	pub     min_version  u64
	pub     kernel_size  u64
	pub     kernel_hash  [32]u8
	pub     boot_version u64
	pub     cmdline_len  u32
	pub     digest       [32]u8 // SHA-256 of the header + cmdline + optional addon digest
	pub     addon_digest [32]u8 // all-zero unless manifest_flag_allow_addon is set
}

pub fn parse_manifest(buf &u8, len u64, mut out &Manifest) bool {
	if len < manifest_size {
		return false
	}
	mut magic := u64(0)
	if !read_le64(buf, len, 0, &magic) || magic != manifest_magic {
		return false
	}
	if !read_le32(buf, len, 8, &out.version) || out.version != manifest_version {
		return false
	}
	if !read_le32(buf, len, 12, &out.flags) {
		return false
	}
	if !read_le64(buf, len, 16, &out.total_len) || out.total_len != manifest_size {
		return false
	}
	if !read_le64(buf, len, 24, &out.min_version) {
		return false
	}
	mut entry_count := u32(0)
	if !read_le32(buf, len, 32, &entry_count) || entry_count != 1 {
		return false
	}
	if !read_le64(buf, len, 40, &out.kernel_size) || out.kernel_size == 0 {
		return false
	}
	for i := 0; i < 32; i++ {
		unsafe {
			out.kernel_hash[i] = buf[48 + i]
		}
	}
	if !read_le64(buf, len, 80, &out.boot_version) || out.boot_version < out.min_version {
		return false
	}
	if !read_le32(buf, len, 88, &out.cmdline_len) || out.cmdline_len > max_cmdline_len {
		return false
	}
	// The digest authenticates the 96-byte header AND the trailing cmdline
	// bytes, plus a 32-byte addon SHA-256 when manifest_flag_allow_addon is
	// set, so an enrolled digest pins the exact cmdline and addon image too.
	mut expected_len := manifest_size + u64(out.cmdline_len)
	if (out.flags & manifest_flag_allow_addon) != 0 {
		expected_len += addon_digest_size
	}
	if len != expected_len {
		return false
	}
	for i := 0; i < 32; i++ {
		unsafe {
			out.addon_digest[i] = 0
		}
	}
	if (out.flags & manifest_flag_allow_addon) != 0 {
		for i := u64(0); i < addon_digest_size; i++ {
			unsafe {
				out.addon_digest[i] = buf[manifest_size + u64(out.cmdline_len) + i]
			}
		}
	}
	return sha256_sum(buf, len, &out.digest)
}

pub fn manifest_is_zero_hash(hash &[32]u8) bool {
	for i := 0; i < 32; i++ {
		if hash[i] != 0 {
			return false
		}
	}
	return true
}
