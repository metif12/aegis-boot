// SPDX-License-Identifier: MIT
module core

fn test_mb2_header_check() {
	mut img := []u8{len: 64}
	img[0] = 0xd6
	img[1] = 0x50
	img[2] = 0x52
	img[3] = 0xe8 // 0xe85250d6 LE
	img[4] = 4 // arch x86_64 (little-endian u32)
	img[8] = 16 // header length
	// checksum = -(magic + arch + length)
	mut csum := u32(0) - (mb2_magic + mb2_arch_x86_64 + 16)
	for i := 0; i < 4; i++ {
		img[12 + i] = u8(csum >> (u32(i) * 8))
	}
	assert has_mb2_header(unsafe { &img[0] }, u64(img.len))
	assert mb2_align8(9) == 16
	assert mb2_align8(16) == 16

	// Bad checksum / misaligned header are rejected.
	img[12] ^= 1
	assert !has_mb2_header(unsafe { &img[0] }, u64(img.len))
	img[12] ^= 1
	img[0] = 0
	assert !has_mb2_header(unsafe { &img[0] }, u64(img.len))
}

fn test_mb2_tag_writes() {
	mut buf := []u8{len: 32}
	assert mb2_tag_header(unsafe { &buf[0] }, u64(buf.len), 0, mb2_tag_mmap, 24)
	assert buf[0] == 6 && buf[4] == 24
	assert mb2_write64(unsafe { &buf[0] }, u64(buf.len), 8, 0x1122334455667788)
	assert buf[8] == 0x88 && buf[15] == 0x11
	assert !mb2_write64(unsafe { &buf[0] }, u64(buf.len), 26, 1)
}
