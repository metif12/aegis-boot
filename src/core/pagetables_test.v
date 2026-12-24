// SPDX-License-Identifier: MIT
module core

fn test_paging_indices() {
	v := u64(0xffffffff80001234)
	assert pml4_index(v) == 511
	assert pdpt_index(v) == 510
	assert pd_index(v) == 0
	assert pt_index(v) == 1
	h := u64(0xffff800000003000)
	assert pml4_index(h) == 256
	assert pdpt_index(h) == 0
	assert pd_index(h) == 0
	assert pt_index(h) == 3
}

fn test_paging_entries() {
	assert entry_4k(0x2000, true, true) == 0x2003
	assert entry_4k(0x2000, false, true) == 0x2001
	assert (entry_4k(0x2000, true, false) & page_nx) != 0
	assert entry_2m(0x400000, true) == 0x400083
	assert entry_2m_flags(0x400000, page_pcd) == 0x40008b
	assert entry_2m_flags(0x400000, page_pcd | page_pat_2m) == 0x40108b
	assert align_up(0x1001, 0x1000) == 0x2000
	assert align_up(0x2000, 0x1000) == 0x2000
}

fn test_aarch64_entries() {
	assert a64_table_entry(0x400000) == 0x400000 | a64_valid | a64_table | a64_sh_inner | a64_af
	e := a64_block_2m(0x200000, 0)
	assert e == 0x200000 | a64_valid | a64_sh_inner | a64_af
	assert (e & a64_table) == 0
	p := a64_page_4k(0x3000, 0, false)
	assert (p & (a64_pxn | a64_uxn)) != 0
	assert (p & a64_ro) == 0
	x := a64_page_4k(0x3000, 0, true)
	assert (x & a64_pxn) == 0
	assert (x & a64_ro) != 0
}
