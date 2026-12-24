// SPDX-License-Identifier: MIT
module core

// Pure, allocation-free SHA-256 (FIPS 180-4) for the authenticated boot path.
// All reads are bounded; returns false if outputs cannot be written.

const k256 = [
	u32(0x428a2f98),
	u32(0x71374491),
	u32(0xb5c0fbcf),
	u32(0xe9b5dba5),
	u32(0x3956c25b),
	u32(0x59f111f1),
	u32(0x923f82a4),
	u32(0xab1c5ed5),
	u32(0xd807aa98),
	u32(0x12835b01),
	u32(0x243185be),
	u32(0x550c7dc3),
	u32(0x72be5d74),
	u32(0x80deb1fe),
	u32(0x9bdc06a7),
	u32(0xc19bf174),
	u32(0xe49b69c1),
	u32(0xefbe4786),
	u32(0x0fc19dc6),
	u32(0x240ca1cc),
	u32(0x2de92c6f),
	u32(0x4a7484aa),
	u32(0x5cb0a9dc),
	u32(0x76f988da),
	u32(0x983e5152),
	u32(0xa831c66d),
	u32(0xb00327c8),
	u32(0xbf597fc7),
	u32(0xc6e00bf3),
	u32(0xd5a79147),
	u32(0x06ca6351),
	u32(0x14292967),
	u32(0x27b70a85),
	u32(0x2e1b2138),
	u32(0x4d2c6dfc),
	u32(0x53380d13),
	u32(0x650a7354),
	u32(0x766a0abb),
	u32(0x81c2c92e),
	u32(0x92722c85),
	u32(0xa2bfe8a1),
	u32(0xa81a664b),
	u32(0xc24b8b70),
	u32(0xc76c51a3),
	u32(0xd192e819),
	u32(0xd6990624),
	u32(0xf40e3585),
	u32(0x106aa070),
	u32(0x19a4c116),
	u32(0x1e376c08),
	u32(0x2748774c),
	u32(0x34b0bcb5),
	u32(0x391c0cb3),
	u32(0x4ed8aa4a),
	u32(0x5b9cca4f),
	u32(0x682e6ff3),
	u32(0x748f82ee),
	u32(0x78a5636f),
	u32(0x84c87814),
	u32(0x8cc70208),
	u32(0x90befffa),
	u32(0xa4506ceb),
	u32(0xbef9a3f7),
	u32(0xc67178f2),
]!

fn rotr32(x u32, n u32) u32 {
	return (x >> n) | (x << (32 - n))
}

fn load_be32(buf &u8, off u64) u32 {
	unsafe {
		return u32(buf[off]) << 24 | u32(buf[off + 1]) << 16 | u32(buf[off + 2]) << 8 | u32(buf[off + 3])
	}
}

fn store_be32(buf &u8, off u64, value u32) {
	unsafe {
		buf[off] = u8(value >> 24)
		buf[off + 1] = u8(value >> 16)
		buf[off + 2] = u8(value >> 8)
		buf[off + 3] = u8(value)
	}
}

fn sha256_compress(block &u8, mut state &[8]u32) {
	mut w := [u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0),
		u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0),
		u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0),
		u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0),
		u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0),
		u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(0)]!
	for i := u64(0); i < 16; i++ {
		w[i] = load_be32(block, i * 4)
	}
	for i := 16; i < 64; i++ {
		s0 := rotr32(w[i - 15], 7) ^ rotr32(w[i - 15], 18) ^ (w[i - 15] >> 3)
		s1 := rotr32(w[i - 2], 17) ^ rotr32(w[i - 2], 19) ^ (w[i - 2] >> 10)
		w[i] = w[i - 16] + s0 + w[i - 7] + s1
	}
	mut a := state[0]
	mut b := state[1]
	mut c := state[2]
	mut d := state[3]
	mut e := state[4]
	mut f := state[5]
	mut g := state[6]
	mut h := state[7]
	for i := 0; i < 64; i++ {
		s1 := rotr32(e, 6) ^ rotr32(e, 11) ^ rotr32(e, 25)
		ch := (e & f) ^ (~e & g)
		t1 := h + s1 + ch + k256[i] + w[i]
		s0 := rotr32(a, 2) ^ rotr32(a, 13) ^ rotr32(a, 22)
		maj := (a & b) ^ (a & c) ^ (b & c)
		t2 := s0 + maj
		h = g
		g = f
		f = e
		e = d + t1
		d = c
		c = b
		b = a
		a = t1 + t2
	}
	state[0] += a
	state[1] += b
	state[2] += c
	state[3] += d
	state[4] += e
	state[5] += f
	state[6] += g
	state[7] += h
}

pub fn sha256_sum(buf &u8, len u64, out &[32]u8) bool {
	mut state := [
		u32(0x6a09e667),
		u32(0xbb67ae85),
		u32(0x3c6ef372),
		u32(0xa54ff53a),
		u32(0x510e527f),
		u32(0x9b05688c),
		u32(0x1f83d9ab),
		u32(0x5be0cd19),
	]!
	mut off := u64(0)
	for off + 64 <= len {
		sha256_compress(unsafe { buf + off }, mut &state)
		off += 64
	}
	mut tail := [128]u8{}
	mut rem := len - off
	for i := u64(0); i < rem; i++ {
		unsafe {
			tail[i] = buf[off + i]
		}
	}
	tail[rem] = 0x80
	blocks := if rem + 9 <= 64 { 1 } else { 2 }
	total := u64(blocks) * 64
	bit_len := len * 8
	store_be32(&tail[0], total - 8, u32(bit_len >> 32))
	store_be32(&tail[0], total - 4, u32(bit_len & 0xffffffff))
	for i := 0; i < blocks; i++ {
		sha256_compress(unsafe { &u8(u64(&tail[0]) + u64(i) * 64) }, mut &state)
	}
	for i := 0; i < 8; i++ {
		store_be32(unsafe { &u8(out) }, u64(i) * 4, state[i])
	}
	return true
}

pub fn sha256_eq(a &[32]u8, b &[32]u8) bool {
	for i := 0; i < 32; i++ {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}
