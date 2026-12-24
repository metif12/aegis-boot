// SPDX-License-Identifier: MIT
module core

fn test_manifest_parse_and_digest() {
	mut buf := []u8{len: int(manifest_size)}
	buf[0] = `A`
	buf[1] = `E`
	buf[2] = `G`
	buf[3] = `A`
	buf[4] = `M`
	buf[5] = `F`
	buf[6] = `T`
	buf[7] = `1`
	buf[8] = 1 // version
	buf[12] = 3 // flags
	buf[16] = 96 // total_len
	buf[24] = 7 // min_version
	buf[32] = 1 // entry_count
	buf[40] = 0x34 // kernel_size
	buf[48] = 0xaa // kernel_hash[0]
	buf[80] = 9 // boot_version
	buf[88] = 0 // cmdline_len
	mut m := Manifest{}
	assert parse_manifest(unsafe { &buf[0] }, manifest_size, mut &m)
	assert m.flags == 3
	assert m.kernel_size == 0x34
	assert m.kernel_hash[0] == 0xaa
	assert m.boot_version == 9
	assert !manifest_is_zero_hash(&m.digest)
	mut zero := [32]u8{}
	assert manifest_is_zero_hash(&zero)
	// Reject tampered digest/fields after recomputation check.
	mut other := m.digest
	other[0] ^= 1
	assert !sha256_eq(&m.digest, &other)
	buf[16] = 64 // wrong total_len
	assert !parse_manifest(unsafe { &buf[0] }, manifest_size, mut &m)
}

fn test_manifest_cmdline_is_authenticated() {
	mut buf := []u8{len: int(manifest_size) + 7}
	buf[0] = `A`
	buf[1] = `E`
	buf[2] = `G`
	buf[3] = `A`
	buf[4] = `M`
	buf[5] = `F`
	buf[6] = `T`
	buf[7] = `1`
	buf[8] = 1
	buf[16] = 96
	buf[32] = 1
	buf[40] = 0x34
	buf[48] = 0xaa
	buf[80] = 9
	buf[88] = 7
	for i := 0; i < 7; i++ {
		buf[96 + i] = `a` + u8(i)
	}
	mut m := Manifest{}
	assert parse_manifest(unsafe { &buf[0] }, u64(buf.len), mut &m)
	assert m.cmdline_len == 7
	mut expected := [32]u8{}
	assert sha256_sum(unsafe { &buf[0] }, u64(buf.len), &expected)
	assert sha256_eq(&m.digest, &expected)
	// Tampering with a single command line byte invalidates the digest.
	buf[98] = `Z`
	mut tampered := Manifest{}
	assert parse_manifest(unsafe { &buf[0] }, u64(buf.len), mut &tampered)
	assert !sha256_eq(&m.digest, &tampered.digest)
	// Truncated or extended command line is rejected outright.
	assert !parse_manifest(unsafe { &buf[0] }, u64(buf.len) - 1, mut &tampered)
	assert !parse_manifest(unsafe { &buf[0] }, u64(buf.len) + 1, mut &tampered)
}
