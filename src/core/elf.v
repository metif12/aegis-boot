// SPDX-License-Identifier: MIT
module core

pub const elf_magic = u32(0x464c457f) // 0x7f 'E' 'L' 'F'
pub const pt_load = u32(1)
pub const pf_x = u32(1)
pub const pf_w = u32(2)
pub const pf_r = u32(4)

pub struct Elf64Info {
	pub     entry     u64
	pub     phoff     u64
	pub     phentsize u16
	pub     phnum     u16
}

pub struct Elf64Phdr {
	pub     p_type   u32
	pub     p_flags  u32
	pub     p_offset u64
	pub     p_vaddr  u64
	pub     p_paddr  u64
	pub     p_filesz u64
	pub     p_memsz  u64
	pub     p_align  u64
}

// Strict ELF64 little-endian header check. No allocations; all reads bounded.
pub fn parse_elf64_header(buf &u8, len u64, out &Elf64Info) bool {
	if len < 64 {
		return false
	}
	mut magic := u32(0)
	if !read_le32(buf, len, 0, &magic) || magic != elf_magic {
		return false
	}
	unsafe {
		if buf[4] != 2 || buf[5] != 1 || buf[6] != 1 { // ELF64, little-endian, EV_CURRENT
			return false
		}
	}
	if !read_le64(buf, len, 0x18, &out.entry) {
		return false
	}
	if !read_le64(buf, len, 0x20, &out.phoff) {
		return false
	}
	if !read_le16(buf, len, 0x36, &out.phentsize) || out.phentsize < 56 {
		return false
	}
	if !read_le16(buf, len, 0x38, &out.phnum) || out.phnum == 0 {
		return false
	}
	// Bounded total program header table.
	total := u64(out.phnum) * u64(out.phentsize)
	if out.phoff > len || len - out.phoff < total {
		return false
	}
	return true
}

pub fn read_elf64_phdr(buf &u8, len u64, info &Elf64Info, index u16, out &Elf64Phdr) bool {
	if index >= info.phnum {
		return false
	}
	off := info.phoff + u64(index) * u64(info.phentsize)
	if off > len || len - off < 56 {
		return false
	}
	if !read_le32(buf, len, off, &out.p_type) {
		return false
	}
	if !read_le32(buf, len, off + 4, &out.p_flags) {
		return false
	}
	if !read_le64(buf, len, off + 8, &out.p_offset) {
		return false
	}
	if !read_le64(buf, len, off + 16, &out.p_vaddr) {
		return false
	}
	if !read_le64(buf, len, off + 24, &out.p_paddr) {
		return false
	}
	if !read_le64(buf, len, off + 32, &out.p_filesz) {
		return false
	}
	if !read_le64(buf, len, off + 40, &out.p_memsz) {
		return false
	}
	if !read_le64(buf, len, off + 48, &out.p_align) {
		return false
	}
	return true
}

// Compute the lowest and highest virtual addresses of PT_LOAD segments.
pub fn elf64_load_bounds(buf &u8, len u64, info &Elf64Info, low &u64, high &u64) bool {
	mut first := true
	mut lo := u64(0)
	mut hi := u64(0)
	for i := u16(0); i < info.phnum; i++ {
		mut ph := Elf64Phdr{}
		if !read_elf64_phdr(buf, len, info, i, &ph) {
			return false
		}
		if ph.p_type != pt_load || ph.p_memsz == 0 {
			continue
		}
		if ph.p_filesz > ph.p_memsz {
			return false
		}
		end := ph.p_vaddr + ph.p_memsz
		if end < ph.p_vaddr {
			return false // overflow
		}
		if first || ph.p_vaddr < lo {
			lo = ph.p_vaddr
		}
		if first || end > hi {
			hi = end
		}
		first = false
	}
	if first {
		return false
	}
	unsafe {
		*low = lo
		*high = hi
	}
	return true
}
