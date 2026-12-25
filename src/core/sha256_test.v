// SPDX-License-Identifier: MIT
module core

import os

fn test_sha256_lofi() {
	path := if os.exists('loom/target/loom.elf') {
		'loom/target/loom.elf'
	} else {
		'../loom/target/loom.elf'
	}
	if !os.exists(path) {
		return
	}
	data := os.read_file(path) or { assert false }
	mut out := [32]u8{}
	assert sha256_sum(unsafe { &data[0] }, u64(data.len), &out)
	// Cross-check against the kernel hash in the signed manifest if present.
	if os.exists('build/aegis.mft') {
		mft := os.read_file('build/aegis.mft') or { assert false }
		if mft.len >= 80 {
			mut expected_size := u64(0)
			for i := u64(0); i < 8; i++ {
				expected_size |= u64(mft[40 + i]) << (i * 8)
			}
			if expected_size == u64(data.len) {
				for i := 0; i < 32; i++ {
					assert out[i] == mft[48 + i]
				}
			}
		}
	}
}

fn test_sha256_vectors() {
	mut out := [32]u8{}
	// SHA-256("") = e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
	assert sha256_sum(unsafe { &u8(0) }, 0, &out)
	empty := [
		u8(0xe3),
		u8(0xb0),
		u8(0xc4),
		u8(0x42),
		u8(0x98),
		u8(0xfc),
		u8(0x1c),
		u8(0x14),
		u8(0x9a),
		u8(0xfb),
		u8(0xf4),
		u8(0xc8),
		u8(0x99),
		u8(0x6f),
		u8(0xb9),
		u8(0x24),
		u8(0x27),
		u8(0xae),
		u8(0x41),
		u8(0xe4),
		u8(0x64),
		u8(0x9b),
		u8(0x93),
		u8(0x4c),
		u8(0xa4),
		u8(0x95),
		u8(0x99),
		u8(0x1b),
		u8(0x78),
		u8(0x52),
		u8(0xb8),
		u8(0x55),
	]!
	assert sha256_eq(&out, &empty)

	// SHA-256("abc") = ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
	abc := [u8(97), u8(98), u8(99)]!
	assert sha256_sum(unsafe { &abc[0] }, 3, &out)
	mut want := [
		u8(0xba),
		u8(0x78),
		u8(0x16),
		u8(0xbf),
		u8(0x8f),
		u8(0x01),
		u8(0xcf),
		u8(0xea),
		u8(0x41),
		u8(0x41),
		u8(0x40),
		u8(0xde),
		u8(0x5d),
		u8(0xae),
		u8(0x22),
		u8(0x23),
		u8(0xb0),
		u8(0x03),
		u8(0x61),
		u8(0xa3),
		u8(0x96),
		u8(0x17),
		u8(0x7a),
		u8(0x9c),
		u8(0xb4),
		u8(0x10),
		u8(0xff),
		u8(0x61),
		u8(0xf2),
		u8(0x00),
		u8(0x15),
		u8(0xad),
	]!
	assert sha256_eq(&out, &want)
	want[0] = 0
	assert !sha256_eq(&out, &want)
}

fn test_sha256_55a() {
	mut data := [u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97)]!
	mut out := [32]u8{}
	assert sha256_sum(unsafe { &data[0] }, 55, &out)
	mut want := [
		u8(0x9f),
		u8(0x43),
		u8(0x90),
		u8(0xf8),
		u8(0xd3),
		u8(0x0c),
		u8(0x2d),
		u8(0xd9),
		u8(0x2e),
		u8(0xc9),
		u8(0xf0),
		u8(0x95),
		u8(0xb6),
		u8(0x5e),
		u8(0x2b),
		u8(0x9a),
		u8(0xe9),
		u8(0xb0),
		u8(0xa9),
		u8(0x25),
		u8(0xa5),
		u8(0x25),
		u8(0x8e),
		u8(0x24),
		u8(0x1c),
		u8(0x9f),
		u8(0x1e),
		u8(0x91),
		u8(0x0f),
		u8(0x73),
		u8(0x43),
		u8(0x18),
	]!
	assert sha256_eq(&out, &want)
}

fn test_sha256_exact_block() {
	mut data := [u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97)]!
	mut out := [32]u8{}
	assert sha256_sum(unsafe { &data[0] }, 64, &out)
	mut want := [
		u8(0xff),
		u8(0xe0),
		u8(0x54),
		u8(0xfe),
		u8(0x7a),
		u8(0xe0),
		u8(0xcb),
		u8(0x6d),
		u8(0xc6),
		u8(0x5c),
		u8(0x3a),
		u8(0xf9),
		u8(0xb6),
		u8(0x1d),
		u8(0x52),
		u8(0x09),
		u8(0xf4),
		u8(0x39),
		u8(0x85),
		u8(0x1d),
		u8(0xb4),
		u8(0x3d),
		u8(0x0b),
		u8(0xa5),
		u8(0x99),
		u8(0x73),
		u8(0x37),
		u8(0xdf),
		u8(0x15),
		u8(0x46),
		u8(0x68),
		u8(0xeb),
	]!
	assert sha256_eq(&out, &want)
}

fn test_sha256_multiblock() {
	// 64 'a' + "abc": verifies multi-block streaming.
	mut data := [u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97), u8(97),
		u8(98), u8(99)]!
	mut out := [32]u8{}
	assert sha256_sum(unsafe { &data[0] }, 67, &out)
	mut want := [
		u8(0x18),
		u8(0x91),
		u8(0x7c),
		u8(0x88),
		u8(0x75),
		u8(0x94),
		u8(0xf9),
		u8(0x5a),
		u8(0x0a),
		u8(0x81),
		u8(0x70),
		u8(0x1c),
		u8(0x58),
		u8(0x95),
		u8(0x33),
		u8(0xff),
		u8(0x21),
		u8(0xc7),
		u8(0x4b),
		u8(0x1f),
		u8(0xb5),
		u8(0x67),
		u8(0xe4),
		u8(0x52),
		u8(0x12),
		u8(0x72),
		u8(0xf3),
		u8(0x78),
		u8(0x15),
		u8(0xa6),
		u8(0x42),
		u8(0x75),
	]!
	assert sha256_eq(&out, &want)
}
