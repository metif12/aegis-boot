// SPDX-License-Identifier: MIT
module main

import core

fn C.aegis_puts_ascii(text &u8, len u64)

// 'AEGIS P0 OK\n' plus NUL. Fixed byte array: with -no-builtin, V strings have
// no builtin properties in the freestanding target.
const banner = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(32),
	u8(80),
	u8(48),
	u8(32),
	u8(79),
	u8(75),
	u8(10),
	u8(0),
]!

@[export: 'aegis_main']
pub fn aegis_main(image_handle voidptr, system_table voidptr) u64 {
	// Exercise the shared checked-reader core module in the UEFI target.
	mut probe := u64(0)
	core.read_le64(unsafe { &banner[0] }, 12, 0, &probe)
	C.aegis_puts_ascii(unsafe { &banner[0] }, 12)
	return 0
}
