// SPDX-License-Identifier: MIT
module core

fn bls_eq(buf &[]u8, n u64, expected string) bool {
	if u64(buf.len) < n || n != u64(expected.len) {
		return false
	}
	for i := u64(0); i < n; i++ {
		if buf[i] != expected[i] {
			return false
		}
	}
	return true
}

fn test_bls_fixed_width_counter() {
	name := 'aegis+00003-00012.conf'
	mut c := BlsCounter{}
	assert parse_bls_counter(unsafe { &name[0] }, u64(name.len), mut &c)
	assert c.has_counter
	assert c.tries == 3
	assert c.count == 12
	assert !bls_exhausted(&c)

	mut out := []u8{len: 64}
	mut out_len := u64(0)
	assert bls_next_attempt(unsafe { &name[0] }, u64(name.len), mut &out, mut &out_len)
	assert out_len == u64(name.len)
	assert bls_eq(&out, out_len, 'aegis+00002-00013.conf')

	// Variable-width counters and bad suffixes are rejected.
	bad := ['aegis+3-12.conf', 'aegis+0003-00012.conf', 'aegis+00003-12.conf', 'aegis+00003-00012.confx',
		'ae+gis+00003-00012.conf', 'aegis.conf.bak']
	for s in bad {
		mut v := BlsCounter{}
		assert !parse_bls_counter(unsafe { &s[0] }, u64(s.len), mut &v)
	}
	// Plain uncapped entry is accepted.
	plain := 'aegis.conf'
	mut p := BlsCounter{}
	assert parse_bls_counter(unsafe { &plain[0] }, u64(plain.len), mut &p)
	assert !p.has_counter
	assert !bls_exhausted(&p)
	assert !bls_next_attempt(unsafe { &plain[0] }, u64(plain.len), mut &out, mut &out_len)

	// Exhausted entry cannot be booted or advanced.
	done := 'aegis+00000-00099.conf'
	mut d := BlsCounter{}
	assert parse_bls_counter(unsafe { &done[0] }, u64(done.len), mut &d)
	assert bls_exhausted(&d)
	assert !bls_next_attempt(unsafe { &done[0] }, u64(done.len), mut &out, mut &out_len)

	// Counter overflow is refused.
	maxc := 'aegis+00001-99999.conf'
	mut mx := BlsCounter{}
	assert parse_bls_counter(unsafe { &maxc[0] }, u64(maxc.len), mut &mx)
	assert !bls_next_attempt(unsafe { &maxc[0] }, u64(maxc.len), mut &out, mut &out_len)
}

fn test_parse_bls_config() {
	text := 'title Aegis Test\r\nlinux mb2.elf\r\ninitrd initrd.img\r\noptions console=ttyS0 quiet\r\n'
	mut cfg := BlsConfig{}
	assert parse_bls_config(unsafe { &text[0] }, u64(text.len), mut &cfg)
	assert cfg.title_len == 10
	assert cfg.linux_len == 7
	assert cfg.initrd_len == 10
	assert cfg.options_len == 19
	mut linux := ''
	for i := u32(0); i < cfg.linux_len; i++ {
		linux += cfg.linux[i].ascii_str()
	}
	assert linux == 'mb2.elf'
	bad := 'linux ../secret\r\n'
	assert !parse_bls_config(unsafe { &bad[0] }, u64(bad.len), mut &cfg)
	abs := 'linux /etc/passwd\r\n'
	assert !parse_bls_config(unsafe { &abs[0] }, u64(abs.len), mut &cfg)
	empty := 'title Only\r\n'
	assert !parse_bls_config(unsafe { &empty[0] }, u64(empty.len), mut &cfg)
}
