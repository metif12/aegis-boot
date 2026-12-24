// SPDX-License-Identifier: MIT
module core

pub const page_present = u64(1)
pub const page_rw = u64(2)
pub const page_ps = u64(0x80)
pub const page_nx = u64(1) << 63
pub const page_pcd = u64(1) << 3 // PAT2 = UC- with default PAT MSR
pub const page_pat_2m = u64(1) << 12 // 2 MiB PDE PAT bit (PAT5 = WC)

pub fn align_up(value u64, alignment u64) u64 {
	return (value + alignment - 1) & ~(alignment - 1)
}

pub fn align_down(value u64, alignment u64) u64 {
	return value & ~(alignment - 1)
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

pub fn entry_2m_flags(phys u64, extra u64) u64 {
	return (phys & ~u64(0x1fffff)) | page_present | page_rw | page_ps | extra
}

pub fn entry_2m(phys u64, writable bool) u64 {
	return entry_2m_flags(phys, 0)
}

// AArch64, 4 KiB granule, 48-bit VA (VMSAv8-64).
pub const a64_valid = u64(1)
pub const a64_table = u64(1 << 1)
pub const a64_sh_inner = u64(3 << 8)
pub const a64_af = u64(1 << 10)
pub const a64_ro = u64(1 << 7) // AP[2]: read-only at EL1
pub const a64_pxn = u64(1 << 53)
pub const a64_uxn = u64(1 << 54)

pub fn a64_table_entry(phys u64) u64 {
	return (phys & ~u64(0xfff)) | a64_valid | a64_table | a64_sh_inner | a64_af
}

pub fn a64_block_2m(phys u64, attr_index u64) u64 {
	return (phys & ~u64(0x1fffff)) | a64_valid | a64_sh_inner | a64_af | (attr_index << 2)
}

pub fn a64_page_4k(phys u64, attr_index u64, executable bool) u64 {
	mut e := (phys & ~u64(0xfff)) | a64_valid | a64_sh_inner | a64_af | (attr_index << 2)
	if executable {
		e |= a64_ro // W^X: executable kernel pages are read-only
	} else {
		e |= a64_pxn | a64_uxn
	}
	return e
}
