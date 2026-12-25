// SPDX-License-Identifier: MIT
module core

import os

fn test_parse_elf64_lofi() {
	// Use the real Loom kernel ELF when available as a host fixture.
	path := if os.exists('loom/target/loom.elf') {
		'loom/target/loom.elf'
	} else {
		'../loom/target/loom.elf'
	}
	if !os.exists(path) {
		return
	}
	data := os.read_file(path) or { assert false }
	mut info := Elf64Info{}
	assert parse_elf64_header(unsafe { &data[0] }, u64(data.len), &info)
	assert info.entry >= 0xffffffff80000000
	assert info.phentsize == 56
	assert info.phnum == 9
	mut lo := u64(0)
	mut hi := u64(0)
	assert elf64_load_bounds(unsafe { &data[0] }, u64(data.len), &info, &lo, &hi)
	assert lo == 0xffffffff80000000
	assert hi > lo
	mut count := 0
	for i := u16(0); i < info.phnum; i++ {
		mut ph := Elf64Phdr{}
		assert read_elf64_phdr(unsafe { &data[0] }, u64(data.len), &info, i, &ph)
		if ph.p_type == pt_load {
			count++
		}
	}
	assert count == 4
}

fn test_parse_elf64_rejects_truncated() {
	mut zeros := []u8{len: 64}
	zeros[0] = 0x7f
	zeros[1] = `E`
	zeros[2] = `L`
	zeros[3] = `F`
	zeros[4] = 2
	zeros[5] = 1
	zeros[6] = 1
	mut info := Elf64Info{}
	assert !parse_elf64_header(unsafe { &zeros[0] }, 63, &info)
	assert parse_elf64_header(unsafe { &zeros[0] }, 64, &info) == false // phnum=0
}
