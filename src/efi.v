// SPDX-License-Identifier: MIT
// UEFI glue ported from src/efi/entry.c to V (Phase 1: memory access helpers).
module main

// C functions still in src/efi/entry.c (not yet ported).
fn C.aegis_fail(code u64, value u64)
fn C.memcpy(dest voidptr, src voidptr, count int) voidptr
fn C.memset(dest voidptr, value int, count int) voidptr

// Checked physical memory access helpers (UEFI identity mapping).
@[export: 'aegis_read64']
pub fn aegis_read64(addr u64) u64 {
	unsafe {
		p := &u64(voidptr(addr))
		return *p
	}
}

@[export: 'aegis_write64']
pub fn aegis_write64(addr u64, value u64) {
	unsafe {
		p := &u64(voidptr(addr))
		*p = value
	}
}

@[export: 'aegis_copy']
pub fn aegis_copy(dest u64, src u64, len u64) {
	C.memcpy(voidptr(dest), voidptr(src), int(len))
}

@[export: 'aegis_zero']
pub fn aegis_zero(dest u64, len u64) {
	C.memset(voidptr(dest), 0, int(len))
}

// V's heap for escaped fixed arrays: a pre-reserved bump arena so no UEFI
// Boot Services are ever needed after ExitBootServices.
__global g_vheap &u8 = unsafe { nil }
__global g_vheap_size u64 = 0
__global g_vheap_used u64 = 0

@[export: 'aegis_vheap_init']
pub fn aegis_vheap_init(base u64, size u64) {
	unsafe {
		g_vheap = &u8(voidptr(base))
	}
	g_vheap_size = size
	g_vheap_used = 0
}

@[export: 'memdup']
pub fn memdup(src voidptr, len uint) voidptr {
	aligned := (len + 15) & ~uint(15)
	if unsafe { g_vheap == nil } || aligned > g_vheap_size - g_vheap_used {
		C.aegis_fail(0x42, u64(len))
	}
	unsafe {
		p := voidptr(g_vheap + g_vheap_used)
		g_vheap_used += aligned
		C.memcpy(p, src, int(len))
		return p
	}
}

@[export: 'memdup_noscan']
pub fn memdup_noscan(src voidptr, len uint) voidptr {
	return memdup(src, len)
}

@[export: 'v_fixed_index']
pub fn v_fixed_index(index int, len int) int {
	if index < 0 || index >= len {
		C.aegis_fail(0x40, u64(index))
	}
	return index
}

@[export: 'v_fixed_index_u64']
pub fn v_fixed_index_u64(index u64, len u64) u64 {
	if index >= len {
		C.aegis_fail(0x41, index)
	}
	return index
}

// Quiesce legacy 8259 PIC IRQs.
@[export: 'aegis_quiesce_interrupts']
pub fn aegis_quiesce_interrupts() {
	unsafe {
		p1 := &u8(voidptr(0x21))
		*p1 = 0xff
		p2 := &u8(voidptr(0xa1))
		*p2 = 0xff
	}
}

// GDT descriptor (filled before handoff).
__global g_gdt [8]u64 = [u64(0), 0x00009a000000ffff, 0x000092000000ffff, 0x00cf9a000000ffff,
	0x00cf92000000ffff, 0x00a09a0000000000, 0x00a0920000000000, 0]!
__global g_gdtr [10]u8 = [u8(0x3f), 0, 0, 0, 0, 0, 0, 0, 0, 0]!

@[export: 'aegis_gdt_descriptor']
pub fn aegis_gdt_descriptor() u64 {
	base := u64(voidptr(&g_gdt[0]))
	for i := 0; i < 8; i++ {
		unsafe {
			g_gdtr[2 + i] = u8(base >> (i * 8))
		}
	}
	return u64(voidptr(&g_gdtr[0]))
}
