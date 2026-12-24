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
