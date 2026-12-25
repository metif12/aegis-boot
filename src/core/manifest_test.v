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

fn test_manifest_single_byte_tamper_property() {
	mut buf := []u8{len: int(manifest_size) + 10}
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
	buf[88] = 10
	buf[88 + 1] = 0 // cmdline_len low byte = 10
	for i := 0; i < 10; i++ {
		buf[96 + i] = `x`
	}
	mut base := Manifest{}
	assert parse_manifest(unsafe { &buf[0] }, u64(buf.len), mut &base)
	for i := 0; i < buf.len; i++ {
		mut copy := buf.clone()
		copy[i] ^= 0x01
		mut other := Manifest{}
		if parse_manifest(unsafe { &copy[0] }, u64(copy.len), mut &other) {
			// No single-byte mutation can preserve the enrolled digest.
			assert !sha256_eq(&base.digest, &other.digest)
		}
	}
}

fn test_manifest_addon_digest() {
	mut buf := []u8{len: int(manifest_size) + 7 + int(addon_digest_size)}
	buf[0] = `A`
	buf[1] = `E`
	buf[2] = `G`
	buf[3] = `A`
	buf[4] = `M`
	buf[5] = `F`
	buf[6] = `T`
	buf[7] = `1`
	buf[8] = 1
	buf[12] = u8(manifest_flag_allow_addon)
	buf[16] = 96
	buf[32] = 1
	buf[40] = 0x34
	buf[48] = 0xaa
	buf[80] = 9
	buf[88] = 7
	for i := 0; i < 7; i++ {
		buf[96 + i] = `c` + u8(i)
	}
	for i := 0; i < 32; i++ {
		buf[103 + i] = u8(i + 1)
	}
	mut m := Manifest{}
	assert parse_manifest(unsafe { &buf[0] }, u64(buf.len), mut &m)
	assert m.flags == manifest_flag_allow_addon
	assert m.addon_digest[0] == 1
	assert m.addon_digest[31] == 32
	mut expected := [32]u8{}
	assert sha256_sum(unsafe { &buf[0] }, u64(buf.len), &expected)
	assert sha256_eq(&m.digest, &expected)
	// Missing or truncated addon digest is rejected.
	assert !parse_manifest(unsafe { &buf[0] }, manifest_size + 7, mut &m)
	assert !parse_manifest(unsafe { &buf[0] }, u64(buf.len) - 1, mut &m)
	// Tampering with the addon digest changes the enrolled digest.
	buf[104] ^= 1
	mut tampered := Manifest{}
	assert parse_manifest(unsafe { &buf[0] }, u64(buf.len), mut &tampered)
	assert !sha256_eq(&m.digest, &tampered.digest)
}
