// SPDX-License-Identifier: MIT
// BLS fixed-width boot counting (systemd-boot compatible suffix grammar).
// Suffix: "+<tries>-<counter>.conf" with exactly 5 decimal digits per field.
// Fixed width keeps FAT32 long-file-name updates length-preserving so the
// counter increment can be done as an atomic same-length rename.

module core

pub const bls_counter_width = u64(5)
pub const bls_max_counter = u32(99999)
pub const bls_suffix_len = u64(1 + 5 + 1 + 5 + 5) // "+TTTTT-CCCCC.conf"

pub struct BlsCounter {
	pub     has_counter bool
	pub     tries       u32
	pub     count       u32
	pub     suffix_off  u64 // byte offset of '+'
}

pub const bls_max_config_len = u64(4096)
pub const bls_path_cap = u64(64)
pub const bls_opt_cap = u64(128)

pub struct BlsConfig {
	pub     title_len   u32
	pub     linux_len   u32
	pub     initrd_len  u32
	pub     options_len u32
	pub     title       [32]u8
	pub     linux       [bls_path_cap]u8
	pub     initrd      [bls_path_cap]u8
	pub     options     [bls_opt_cap]u8
}

fn digit_val(c u8) u32 {
	if c >= `0` && c <= `9` {
		return u32(c - `0`)
	}
	return 10
}

fn parse_field(buf &u8, off u64, mut out &u32) bool {
	mut v := u32(0)
	for i := u64(0); i < bls_counter_width; i++ {
		d := digit_val(unsafe { buf[off + i] })
		if d > 9 {
			return false
		}
		v = v * 10 + d
	}
	if v > bls_max_counter {
		return false
	}
	unsafe {
		*out = v
	}
	return true
}

fn write_field(mut buf &[]u8, off u64, v u32) {
	mut n := v
	for i := u64(bls_counter_width); i > 0; i-- {
		buf[off + i - 1] = u8(`0` + u8(n % 10))
		n /= 10
	}
}

// Parse a BLS Type #1 entry filename. Returns false on malformed or
// variable-width counters; absence of a counter is valid (has_counter=false).
pub fn parse_bls_counter(buf &u8, len u64, mut out &BlsCounter) bool {
	unsafe {
		out.has_counter = false
		out.tries = 0
		out.count = 0
		out.suffix_off = 0
	}
	if len < 5 || len > 4096 {
		return false
	}
	// Require .conf suffix (5 bytes including the dot).
	if unsafe { buf[len - 5] } != `.` || unsafe { buf[len - 4] } != `c`
		|| unsafe { buf[len - 3] } != `o` || unsafe { buf[len - 2] } != `n`
		|| unsafe { buf[len - 1] } != `f` {
		return false
	}
	stem := len - 5
	if stem == 0 {
		return false
	}
	if stem >= bls_suffix_len - 5 {
		off := stem - (bls_suffix_len - 5)
		if unsafe { buf[off] } != `+` || unsafe { buf[off + 6] } != `-` {
			return false
		}
		mut tries := u32(0)
		mut count := u32(0)
		if !parse_field(buf, off + 1, mut &tries) || !parse_field(buf, off + 7, mut &count) {
			return false
		}
		unsafe {
			out.has_counter = true
			out.tries = tries
			out.count = count
			out.suffix_off = off
		}
	}
	// Reject any embedded '+'/'-'/NUL in the entry id so names stay canonical.
	mut id_end := stem
	if out.has_counter {
		id_end = out.suffix_off
	}
	if id_end == 0 {
		return false
	}
	for i := u64(0); i < id_end; i++ {
		c := unsafe { buf[i] }
		if c == 0 || c == `+` || c == `-` || c < 32 || c > 126 {
			return false
		}
	}
	return true
}

pub fn bls_exhausted(c &BlsCounter) bool {
	return c.has_counter && c.tries == 0
}

fn bls_safe_path(buf &u8, off u64, len u64) bool {
	if len == 0 || len >= bls_path_cap {
		return false
	}
	if unsafe { buf[off] } == `/` || unsafe { buf[off] } == u8(92) {
		return false
	}
	for i := u64(0); i < len; i++ {
		c := unsafe { buf[off + i] }
		if c < 33 || c > 126 || c == `"` || c == `'` || c == u8(92) {
			return false
		}
		if c == `.` && i + 1 < len && unsafe { buf[off + i + 1] } == `.` {
			return false
		}
	}
	return true
}

// Parse a bounded BLS Type #1 .conf (fixed-width fields, no allocations).
// Only title/linux/initrd/options keys are accepted; unknown keys are ignored.
pub fn parse_bls_config(buf &u8, len u64, mut out &BlsConfig) bool {
	unsafe {
		*out = BlsConfig{}
	}
	if len == 0 || len > bls_max_config_len {
		return false
	}
	mut pos := u64(0)
	for pos < len {
		mut end := pos
		for end < len && unsafe { buf[end] } != u8(10) {
			end++
		}
		mut line_len := end - pos
		if line_len > 0 && line_len <= 512 && unsafe { buf[pos + line_len - 1] } == u8(13) {
			line_len--
		}
		if line_len > 0 {
			mut sp := u64(0)
			for sp < line_len && unsafe { buf[pos + sp] } != ` ` && unsafe { buf[pos + sp] } != u8(9) {
				sp++
			}
			key_len := sp
			mut val := sp
			for val < line_len && (unsafe { buf[pos + val] } == ` ` || unsafe { buf[pos + val] } == u8(9)) {
				val++
			}
			vlen := line_len - val
			if key_len == 5 && unsafe { buf[pos] } == `t` && unsafe { buf[pos + 1] } == `i`
				&& unsafe { buf[pos + 2] } == `t` && unsafe { buf[pos + 3] } == `l`
				&& unsafe { buf[pos + 4] } == `e` {
				if vlen > 0 && vlen < out.title.len {
					for i := u64(0); i < vlen; i++ {
						c := unsafe { buf[pos + val + i] }
						if c < 32 || c > 126 {
							return false
						}
						unsafe { out.title[i] = c }
					}
					unsafe { out.title_len = u32(vlen) }
				}
			} else if key_len == 5 && unsafe { buf[pos] } == `l` && unsafe { buf[pos + 1] } == `i`
				&& unsafe { buf[pos + 2] } == `n` && unsafe { buf[pos + 3] } == `u`
				&& unsafe { buf[pos + 4] } == `x` {
				if !bls_safe_path(buf, pos + val, vlen) {
					return false
				}
				for i := u64(0); i < vlen; i++ {
					unsafe { out.linux[i] = buf[pos + val + i] }
				}
				unsafe { out.linux_len = u32(vlen) }
			} else if key_len == 6 && unsafe { buf[pos] } == `i` && unsafe { buf[pos + 1] } == `n`
				&& unsafe { buf[pos + 2] } == `i` && unsafe { buf[pos + 3] } == `t`
				&& unsafe { buf[pos + 4] } == `r` && unsafe { buf[pos + 5] } == `d` {
				if !bls_safe_path(buf, pos + val, vlen) {
					return false
				}
				for i := u64(0); i < vlen; i++ {
					unsafe { out.initrd[i] = buf[pos + val + i] }
				}
				unsafe { out.initrd_len = u32(vlen) }
			} else if key_len == 7 && unsafe { buf[pos] } == `o` && unsafe { buf[pos + 1] } == `p`
				&& unsafe { buf[pos + 2] } == `t` && unsafe { buf[pos + 3] } == `i`
				&& unsafe { buf[pos + 4] } == `o` && unsafe { buf[pos + 5] } == `n`
				&& unsafe { buf[pos + 6] } == `s` {
				if vlen >= out.options.len {
					return false
				}
				for i := u64(0); i < vlen; i++ {
					c := unsafe { buf[pos + val + i] }
					if c < 32 || c > 126 {
						return false
					}
					unsafe { out.options[i] = c }
				}
				unsafe { out.options_len = u32(vlen) }
			}
		}
		pos = end + 1
	}
	return unsafe { out.linux_len > 0 }
}

// Produce the next fixed-width filename after a boot attempt. Returns false
// if the entry has exhausted its tries or the counter would overflow.
// Output length always equals input length (atomic rename invariant).
pub fn bls_next_attempt(buf &u8, len u64, mut out &[]u8, mut out_len &u64) bool {
	mut c := BlsCounter{}
	if !parse_bls_counter(buf, len, mut &c) || !c.has_counter || c.tries == 0 || c.count >= bls_max_counter {
		return false
	}
	if u64(out.len) < len {
		return false
	}
	for i := u64(0); i < len; i++ {
		out[i] = unsafe { buf[i] }
	}
	write_field(mut out, c.suffix_off + 1, c.tries - 1)
	write_field(mut out, c.suffix_off + 7, c.count + 1)
	unsafe {
		*out_len = len
	}
	return true
}
