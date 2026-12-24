// SPDX-License-Identifier: MIT
module core

pub const page_present = u64(1)
pub const page_rw = u64(2)
pub const page_ps = u64(0x80)
pub const page_nx = u64(1) << 63

pub fn align_up(value u64, alignment u64) u64 {
	return (value + alignment - 1) & ~(alignment - 1)
}

pub fn pml4_index(vaddr u64) u64 {
	return (vaddr >> 39) & 0x1ff
}

pub fn pdpt_index(vaddr u64) u64 {
	return (vaddr >> 30) & 0x1ff
}

pub fn pd_index(vaddr u64) u64 {
	return (vaddr >> 21) & 0x1ff
}

pub fn pt_index(vaddr u64) u64 {
	return (vaddr >> 12) & 0x1ff
}

pub fn entry_4k(phys u64, writable bool, executable bool) u64 {
	mut e := (phys & ~u64(0xfff)) | page_present
	if writable {
		e |= page_rw
	}
	if !executable {
		e |= page_nx
	}
	return e
}

pub fn entry_2m(phys u64, writable bool) u64 {
	return (phys & ~u64(0x1fffff)) | page_present | page_rw | page_ps
}
