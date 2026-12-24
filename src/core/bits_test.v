// SPDX-License-Identifier: MIT
module core

fn test_read_le16() {
	buf := [u8(0x34), u8(0x12), u8(0x00)]
	mut v := u16(0)
	assert read_le16(&buf[0], 3, 0, &v)
	assert v == 0x1234
	assert !read_le16(&buf[0], 2, 1, &v)
	assert !read_le16(&buf[0], 0, 0, &v)
	assert !read_le16(&buf[0], u64(-1), 1, &v) // overflow-safe
}

fn test_read_le32() {
	buf := [u8(0x78), u8(0x56), u8(0x34), u8(0x12)]
	mut v := u32(0)
	assert read_le32(&buf[0], 4, 0, &v)
	assert v == 0x12345678
	assert !read_le32(&buf[0], 3, 0, &v)
}

fn test_read_le64() {
	buf := [u8(0xef), u8(0xcd), u8(0xab), u8(0x89), u8(0x67), u8(0x45), u8(0x23), u8(0x01)]
	mut v := u64(0)
	assert read_le64(&buf[0], 8, 0, &v)
	assert v == 0x0123456789abcdef
	assert !read_le64(&buf[0], 7, 0, &v)
	assert !read_le64(&buf[0], 8, 1, &v)
}

fn test_parse_manifest_header() {
	mut buf := []u8{len: 48}
	buf[0] = u8('A')
	buf[1] = u8('E')
	buf[2] = u8('G')
	buf[3] = u8('A')
	buf[4] = u8('M')
	buf[5] = u8('F')
	buf[6] = u8('T')
	buf[7] = u8('1')
	buf[8] = 1 // version
	buf[16] = 48 // total_len
	buf[24] = 7 // min_version
	buf[32] = 2 // entry_count
	mut h := ManifestHeader{}
	assert parse_manifest_header(&buf[0], 48, &h)
	assert h.version == 1
	assert h.total_len == 48
	assert h.min_version == 7
	assert h.entry_count == 2
	buf[16] = 64 // total_len > len -> reject
	assert !parse_manifest_header(&buf[0], 48, &h)
	buf[0] = u8('X') // bad magic -> reject
	assert !parse_manifest_header(&buf[0], 48, &h)
}
