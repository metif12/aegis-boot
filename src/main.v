// SPDX-License-Identifier: MIT
module main

import core

fn C.aegis_puts_ascii(text &u8, len u64)
fn C.aegis_boot_alloc_pages(pages u64) u64
fn C.aegis_boot_alloc_pool(bytes u64) u64
fn C.aegis_boot_get_memmap(size &u64, map voidptr, map_key &u64, desc_size &u64, desc_version &u32) u64
fn C.aegis_boot_exit(map_key u64) u64
fn C.aegis_boot_read_file(path &u8, size &u64) u64
fn C.aegis_boot_read_optional(path &u8, size &u64) u64
fn C.aegis_enum_dir(dir &u8, out_names &u8, name_cap u64, out_lens &u32, max_names u64) u64
fn C.aegis_enter_kernel_hhdm(entry u64, cr3 u64, hhdm u64, stack_top u64)
fn C.aegis_enter_mb2(entry u64, cr3 u64, stack_top u64, mbi_phys u64)
fn C.aegis_smp_start_aps(cr3 u64, ap_stack_base u64, stack_size u64, info_goto_ptrs &u64, apic_ids &u32, ap_count u64, hhdm_offset u64)
fn C.aegis_smp_start_aps_a64(root u64, ap_stack_base u64, stack_size u64, info_goto_ptrs &u64, mpidrs &u32, ap_count u64, hhdm_offset u64)
fn C.aegis_enter_kernel_a64(entry u64, root u64, stack_top u64)
fn C.aegis_quiesce_interrupts()
fn C.aegis_read64(addr u64) u64
fn C.aegis_write64(addr u64, value u64)
fn C.aegis_copy(dest u64, src u64, len u64)
fn C.aegis_zero(dest u64, len u64)
fn C.aegis_fail(code u64, value u64)
fn C.aegis_bsp_lapic_id() u32
fn C.aegis_vheap_init(base u64, size u64)
fn C.aegis_boot_chainload(path &u8) u64
fn C.aegis_secure_boot_active() int
fn C.aegis_addon_run(image_addr u64, image_size u64, hhdm_offset u64, authenticated u64, fb_base u64, fb_width u32, fb_height u32, fb_pitch u32, fb_bpp u16, out_slot &u64) u64
fn C.aegis_tpm_measure(pcr u32, data_addr u64, data_len u64, description &u8) u64
fn C.aegis_find_config_table(guid &u8) u64
fn C.aegis_boot_unix_time() i64
fn C.aegis_tpm_nv_version(out_version &u64) u64
fn C.aegis_gop_framebuffer(base &u64, size &u64, width &u32, height &u32, pitch &u32, bpp &u16, masks &u8) int

const hhdm_offset = u64(0xffff800000000000)
const page_size = u64(4096)
const max_pt_pages = 128
const max_entries = 512
const max_segs = 16
const max_kernel_pages = 16384
const max_mmio = 32

const manifest_path = [
	u8(92),
	u8(66),
	u8(79),
	u8(79),
	u8(84),
	u8(92),
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(46),
	u8(77),
	u8(70),
	u8(84),
	u8(0),
]! // "\BOOT\AEGIS.MFT\0"
const chain_path = [
	u8(92),
	u8(69),
	u8(70),
	u8(73),
	u8(92),
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(92),
	u8(67),
	u8(72),
	u8(65),
	u8(73),
	u8(78),
	u8(46),
	u8(69),
	u8(70),
	u8(73),
	u8(0),
]! // "\EFI\AEGIS\CHAIN.EFI\0"
const mb2_path = [u8(92), u8(109), u8(98), u8(50), u8(46), u8(101), u8(108), u8(102), u8(0)]! // "\mb2.elf\0"
const mb2_bootloader_name = [u8(65), u8(101), u8(103), u8(105), u8(115), u8(0)]! // "Aegis\0"
const addon_path = [
	u8(92),
	u8(69),
	u8(70),
	u8(73),
	u8(92),
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(92),
	u8(65),
	u8(68),
	u8(68),
	u8(79),
	u8(78),
	u8(46),
	u8(69),
	u8(70),
	u8(73),
	u8(0),
]! // "\EFI\AEGIS\ADDON.EFI\0"
const uki_dir_path = [u8(92), u8(69), u8(70), u8(73), u8(92), u8(76), u8(105), u8(110), u8(117),
	u8(120), u8(92), u8(0)]! // "\EFI\Linux\0"
const bls_entries_path = [
	u8(92),
	u8(108),
	u8(111),
	u8(97),
	u8(100),
	u8(101),
	u8(114),
	u8(92),
	u8(101),
	u8(110),
	u8(116),
	u8(114),
	u8(105),
	u8(101),
	u8(115),
	u8(92),
	u8(0),
]! // "\loader\entries\0"
const bls_dir_path = [
	u8(92),
	u8(108),
	u8(111),
	u8(97),
	u8(100),
	u8(101),
	u8(114),
	u8(92),
	u8(101),
	u8(110),
	u8(116),
	u8(114),
	u8(105),
	u8(101),
	u8(115),
	u8(0),
]! // "\loader\entries\0"
const kernel_path = [
	u8(92),
	u8(108),
	u8(111),
	u8(111),
	u8(109),
	u8(46),
	u8(101),
	u8(108),
	u8(102),
	u8(0),
]!

const msg_empty_cmdline = [u8(0)]!

// EFI configuration table GUIDs (mixed-endian encoded as 16 raw bytes).
const guid_acpi2 = [
	u8(0x71),
	u8(0xe8),
	u8(0x68),
	u8(0x88),
	u8(0xf1),
	u8(0xe4),
	u8(0xd3),
	u8(0x11),
	u8(0xbc),
	u8(0x22),
	u8(0x00),
	u8(0x80),
	u8(0xc7),
	u8(0x3c),
	u8(0x88),
	u8(0x81),
]!
const guid_smbios3 = [
	u8(0x44),
	u8(0x15),
	u8(0xfd),
	u8(0xf2),
	u8(0x94),
	u8(0x97),
	u8(0x2c),
	u8(0x4c),
	u8(0x99),
	u8(0x2e),
	u8(0xe5),
	u8(0xcd),
	u8(0xbe),
	u8(0xf6),
	u8(0xeb),
	u8(0xbc),
]!
const guid_smbios2 = [
	u8(0x31),
	u8(0x2d),
	u8(0x9d),
	u8(0xeb),
	u8(0x88),
	u8(0x2d),
	u8(0xd3),
	u8(0x11),
	u8(0x9a),
	u8(0x16),
	u8(0x00),
	u8(0x90),
	u8(0x27),
	u8(0x3f),
	u8(0xc1),
	u8(0x4d),
]!

const msg_start = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(32),
	u8(80),
	u8(49),
	u8(32),
	u8(83),
	u8(84),
	u8(65),
	u8(82),
	u8(84),
	u8(10),
	u8(0),
]! // "AEGIS P1 START\n"
const msg_loaded = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(32),
	u8(69),
	u8(76),
	u8(70),
	u8(32),
	u8(108),
	u8(111),
	u8(97),
	u8(100),
	u8(101),
	u8(100),
	u8(10),
	u8(0),
]! // "AEGIS ELF loaded\n"
const msg_handoff = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(32),
	u8(72),
	u8(65),
	u8(78),
	u8(68),
	u8(79),
	u8(70),
	u8(70),
	u8(10),
	u8(0),
]! // "AEGIS HANDOFF\n"
const msg_aegis_name = [
	u8(65),
	u8(101),
	u8(103),
	u8(105),
	u8(115),
	u8(0),
]! // "Aegis"
const msg_aegis_ver = [
	u8(48),
	u8(46),
	u8(50),
	u8(0),
]! // "0.2"
const msg_auth = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(32),
	u8(65),
	u8(85),
	u8(84),
	u8(72),
	u8(10),
	u8(0),
]! // "AEGIS AUTH\n"
const desc_manifest = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(95),
	u8(77),
	u8(65),
	u8(78),
	u8(73),
	u8(70),
	u8(69),
	u8(83),
	u8(84),
	u8(0),
]! // "AEGIS_MANIFEST"
const desc_kernel = [
	u8(65),
	u8(69),
	u8(71),
	u8(73),
	u8(83),
	u8(95),
	u8(75),
	u8(69),
	u8(82),
	u8(78),
	u8(69),
	u8(76),
	u8(0),
]! // "AEGIS_KERNEL"

__global (
	g_pt_base u64
	g_pt_next u64
)

struct Seg {
	virt  u64
	phys  u64
	size  u64
	flags u32
}

struct MemEntry {
	base  u64
	size  u64
	@type u64
}

fn puts(ptr &u8, len u64) {
	C.aegis_puts_ascii(ptr, len)
}

fn alloc_pages(pages u64) u64 {
	addr := C.aegis_boot_alloc_pages(pages)
	if addr == 0 {
		C.aegis_fail(0x01, pages)
	}
	return addr
}

fn alloc_pool(bytes u64) u64 {
	addr := C.aegis_boot_alloc_pool(bytes)
	if addr == 0 {
		C.aegis_fail(0x02, bytes)
	}
	return addr
}

fn pt_alloc() u64 {
	if g_pt_next >= max_pt_pages {
		C.aegis_fail(0x20, g_pt_next)
	}
	addr := g_pt_base + g_pt_next * page_size
	g_pt_next++
	C.aegis_zero(addr, page_size)
	return addr
}

fn map_4k(pml4 u64, vaddr u64, phys u64, writable bool, executable bool) {
	p4_slot := pml4 + core.pml4_index(vaddr) * 8
	mut pdpt := C.aegis_read64(p4_slot)
	if (pdpt & 1) == 0 {
		pdpt = pt_alloc()
		C.aegis_write64(p4_slot, pdpt | 3)
	}
	pdpt &= ~u64(0xfff)
	pdpt_slot := pdpt + core.pdpt_index(vaddr) * 8
	mut pd := C.aegis_read64(pdpt_slot)
	if (pd & 1) == 0 {
		pd = pt_alloc()
		C.aegis_write64(pdpt_slot, pd | 3)
	}
	pd &= ~u64(0xfff)
	pd_slot := pd + core.pd_index(vaddr) * 8
	mut pt := C.aegis_read64(pd_slot)
	if (pt & 1) == 0 {
		pt = pt_alloc()
		C.aegis_write64(pd_slot, pt | 3)
	}
	pt &= ~u64(0xfff)
	C.aegis_write64(pt + core.pt_index(vaddr) * 8, core.entry_4k(phys, writable, executable))
}

fn map_2m(pml4 u64, vaddr u64, phys u64, extra_flags u64) {
	p4_slot := pml4 + core.pml4_index(vaddr) * 8
	mut pdpt := C.aegis_read64(p4_slot)
	if (pdpt & 1) == 0 {
		pdpt = pt_alloc()
		C.aegis_write64(p4_slot, pdpt | 3)
	}
	pdpt &= ~u64(0xfff)
	pdpt_slot := pdpt + core.pdpt_index(vaddr) * 8
	mut pd := C.aegis_read64(pdpt_slot)
	if (pd & 1) == 0 {
		pd = pt_alloc()
		C.aegis_write64(pdpt_slot, pd | 3)
	}
	pd &= ~u64(0xfff)
	C.aegis_write64(pd + core.pd_index(vaddr) * 8, core.entry_2m_flags(phys, extra_flags))
}

fn a64_map_2m(root u64, vaddr u64, phys u64, attr_index u64) {
	p0_slot := root + core.pml4_index(vaddr) * 8
	mut p1 := C.aegis_read64(p0_slot)
	if (p1 & core.a64_valid) == 0 {
		p1 = pt_alloc()
		C.aegis_write64(p0_slot, core.a64_table_entry(p1))
	}
	p1 &= ~u64(0xfff)
	p1_slot := p1 + core.pdpt_index(vaddr) * 8
	mut p2 := C.aegis_read64(p1_slot)
	if (p2 & core.a64_valid) == 0 {
		p2 = pt_alloc()
		C.aegis_write64(p1_slot, core.a64_table_entry(p2))
	}
	p2 &= ~u64(0xfff)
	C.aegis_write64(p2 + core.pd_index(vaddr) * 8, core.a64_block_2m(phys, attr_index))
}

fn a64_map_4k(root u64, vaddr u64, phys u64, executable bool) {
	p0_slot := root + core.pml4_index(vaddr) * 8
	mut p1 := C.aegis_read64(p0_slot)
	if (p1 & core.a64_valid) == 0 {
		p1 = pt_alloc()
		C.aegis_write64(p0_slot, core.a64_table_entry(p1))
	}
	p1 &= ~u64(0xfff)
	p1_slot := p1 + core.pdpt_index(vaddr) * 8
	mut p2 := C.aegis_read64(p1_slot)
	if (p2 & core.a64_valid) == 0 {
		p2 = pt_alloc()
		C.aegis_write64(p1_slot, core.a64_table_entry(p2))
	}
	p2 &= ~u64(0xfff)
	p2_slot := p2 + core.pd_index(vaddr) * 8
	mut p3 := C.aegis_read64(p2_slot)
	if (p3 & core.a64_valid) == 0 {
		p3 = pt_alloc()
		C.aegis_write64(p2_slot, core.a64_table_entry(p3))
	}
	p3 &= ~u64(0xfff)
	C.aegis_write64(p3 + core.pt_index(vaddr) * 8, core.a64_page_4k(phys, 0, executable))
}

fn file_offset_to_phys(buf &u8, len u64, info &core.Elf64Info, kbase u64, min_vaddr u64, off u64) u64 {
	for i := u16(0); i < info.phnum; i++ {
		mut ph := core.Elf64Phdr{}
		if !core.read_elf64_phdr(buf, len, info, i, &ph) {
			return 0
		}
		if ph.p_type != core.pt_load {
			continue
		}
		if off >= ph.p_offset && off < ph.p_offset + ph.p_filesz {
			if ph.p_vaddr < min_vaddr {
				return 0
			}
			return kbase + (ph.p_vaddr - min_vaddr) + (off - ph.p_offset)
		}
	}
	return 0
}

fn segment_flags(segs &[max_segs]Seg, count u64, vaddr u64) u32 {
	for i := u64(0); i < count; i++ {
		unsafe {
			s := &segs[i]
			if vaddr >= s.virt && vaddr < s.virt + s.size {
				return s.flags
			}
		}
	}
	return 0 // unmapped virtual gap between PT_LOAD segments
}

fn emit_mem_entry(mut entries &[max_entries]MemEntry, mut count &u64, base u64, size u64, @type u64) {
	if size == 0 {
		return
	}
	unsafe {
		if *count >= max_entries {
			C.aegis_fail(0x30, *count)
		}
		entries[*count] = MemEntry{ base: base, size: size, @type: @type }
		*count = *count + 1
	}
}

fn mb2_mem_type(@type u64) u32 {
	if @type == core.memmap_usable {
		return core.mb2_mem_available
	}
	if @type == core.memmap_acpi_reclaimable {
		return core.mb2_mem_acpi_reclaimable
	}
	if @type == core.memmap_acpi_nvs {
		return core.mb2_mem_acpi_nvs
	}
	if @type == core.memmap_bad_memory {
		return core.mb2_mem_bad
	}
	return core.mb2_mem_reserved
}

// Build the Multiboot2 information structure in caller-provided low memory.
// Returns total_size; the physical address is the buffer itself.
fn build_mb2_info(buf &u8, cap u64, entries &[max_entries]MemEntry, count u64, cmdline &u8) u64 {
	mut off := u64(8) // header: total_size + reserved
	mut cmdlen := u64(0)
	for cmdlen < 4096 && unsafe { cmdline[cmdlen] } != 0 {
		cmdlen++
	}
	mut tag_size := core.mb2_align8(8 + cmdlen + 1)
	if off + tag_size > cap {
		C.aegis_fail(0x4f, cap)
	}
	core.mb2_tag_header(buf, cap, off, core.mb2_tag_cmdline, u32(tag_size))
	for i := u64(0); i < cmdlen; i++ {
		unsafe {
			buf[off + 8 + i] = cmdline[i]
		}
	}
	for i := cmdlen; i < tag_size - 8; i++ {
		unsafe {
			buf[off + 8 + i] = 0
		}
	}
	off += tag_size

	tag_size = 16
	core.mb2_tag_header(buf, cap, off, core.mb2_tag_bootloader_name, u32(tag_size))
	for i := u64(0); i < 8; i++ {
		unsafe {
			buf[off + 8 + i] = if i < mb2_bootloader_name.len { mb2_bootloader_name[i] } else { 0 }
		}
	}
	off += tag_size

	tag_size = 16 + count * 24
	if off + tag_size + 8 > cap {
		C.aegis_fail(0x4f, cap)
	}
	core.mb2_tag_header(buf, cap, off, core.mb2_tag_mmap, u32(tag_size))
	core.mb2_write32(buf, cap, off + 8, 24) // entry_size
	core.mb2_write32(buf, cap, off + 12, 0) // entry_version
	for i := u64(0); i < count; i++ {
		mut e := MemEntry{}
		unsafe {
			e = entries[i]
		}
		slot := off + 16 + i * 24
		core.mb2_write64(buf, cap, slot, e.base)
		core.mb2_write64(buf, cap, slot + 8, e.size)
		core.mb2_write32(buf, cap, slot + 16, mb2_mem_type(e.@type))
		core.mb2_write32(buf, cap, slot + 20, 0)
	}
	off += tag_size
	core.mb2_tag_header(buf, cap, off, core.mb2_tag_end, 8)
	off += 8
	core.mb2_write32(buf, cap, 0, u32(off))
	core.mb2_write32(buf, cap, 4, 0)
	return off
}

// Discover enabled Local APIC IDs from ACPI RSDP -> XSDT/RSDT -> MADT.
fn discover_aps(bsp_id u64, mut apic_ids &[core.max_cpus]u32, mut ap_count &u64) {
	unsafe {
		*ap_count = 0
	}
	rsdp := C.aegis_find_config_table(unsafe { &guid_acpi2[0] })
	if rsdp == 0 {
		return
	}
	// RSD PTR: revision @15, RsdtAddress @16 (u32), XsdtAddress @24 (u64).
	rev := u8(C.aegis_read64(rsdp + 8) >> 56)
	mut xsdt := u64(0)
	if rev >= 2 {
		xsdt = C.aegis_read64(rsdp + 24)
	}
	mut table_arr := u64(0)
	mut stride := u64(4)
	if xsdt != 0 {
		table_arr = xsdt + 36
		stride = 8
	} else {
		table_arr = (C.aegis_read64(rsdp + 16) & 0xffffffff) + 36
	}
	if table_arr < 36 {
		return
	}
	header_bytes := C.aegis_read64(table_arr - 36 + 4) & 0xffffffff
	mut entries := u64(0)
	if header_bytes >= 36 && header_bytes <= 65536 {
		entries = (header_bytes - 36) / stride
	} else {
		entries = 256 // conservative bound when header length is implausible
	}
	if entries > 256 {
		entries = 256
	}
	madt_sig := u64(`A`) | u64(`P`) << 8 | u64(`I`) << 16 | u64(`C`) << 24
	for i := u64(0); i < entries; i++ {
		mut addr := C.aegis_read64(table_arr + i * stride)
		if stride == 4 {
			addr &= 0xffffffff
		}
		if addr == 0 || addr < 0x1000 {
			continue
		}
		if (C.aegis_read64(addr) & 0xffffffff) != madt_sig {
			continue
		}
		madt_len := C.aegis_read64(addr + 4) & 0xffffffff
		if madt_len < 44 || madt_len > 65536 {
			continue
		}
		mut found := [core.max_cpus]u32{}
		mut found_count := u64(0)
		$if aegis_arm64 ? {
			if !core.parse_madt_gicc(unsafe { &u8(addr) }, madt_len, mut &found, mut &found_count) {
				continue
			}
		} $else {
			if !core.parse_madt_apics(unsafe { &u8(addr) }, madt_len, mut &found, mut &found_count) {
				continue
			}
		}
		for j := u64(0); j < found_count; j++ {
			id := unsafe { found[j] }
			if u64(id) == bsp_id {
				continue
			}
			c := unsafe { *ap_count }
			if c < core.max_cpus {
				unsafe {
					apic_ids[c] = id
					*ap_count = c + 1
				}
			}
		}
		break
	}
}

fn is_mmio_range(base u64, size u64, mut bases &[max_mmio]u64, mut sizes &[max_mmio]u64, count u64) bool {
	for i := u64(0); i < count; i++ {
		unsafe {
			b := bases[i]
			e := b + sizes[i]
			if base < e && base + size > b {
				return true
			}
		}
	}
	return false
}

fn sort_mem_entries(mut entries &[max_entries]MemEntry, count u64) {
	for i := u64(1); i < count; i++ {
		unsafe {
			key := entries[i]
			j := i
			for j > 0 && entries[j - 1].base > key.base {
				entries[j] = entries[j - 1]
				j--
			}
			entries[j] = key
		}
	}
}

const suffix_efi = [u8(46), u8(101), u8(102), u8(105)]! // ".efi"
const suffix_conf = [u8(46), u8(99), u8(111), u8(110), u8(102)]! // ".conf"

fn ascii_ends_with_ci(buf &u8, base u64, len u64, suffix &u8, slen u64) bool {
	if len < slen {
		return false
	}
	for i := u64(0); i < slen; i++ {
		mut c := unsafe { buf[base + len - slen + i] }
		if c >= `A` && c <= `Z` {
			c += 32
		}
		mut s := unsafe { suffix[i] }
		if s >= `A` && s <= `Z` {
			s += 32
		}
		if c != s {
			return false
		}
	}
	return true
}

fn append_fixed(mut dst &[128]u8, mut pos &u64, src &u8, slen u64, uppercase bool) bool {
	if *pos + slen + 1 > 128 {
		return false
	}
	for i := u64(0); i < slen; i++ {
		mut ch := unsafe { src[i] }
		if uppercase && ch >= `a` && ch <= `z` {
			ch -= 32 // FAT 8.3 short filenames use uppercase
		}
		unsafe {
			dst[*pos + i] = ch
		}
	}
	unsafe {
		*pos += slen
		dst[*pos] = 0
	}
	return true
}

fn wait_forever() {
	for {
	}
}

@[export: 'aegis_main']
pub fn aegis_main(image_handle voidptr, system_table voidptr) u64 {
	puts(unsafe { &msg_start[0] }, 15)
	// Pre-reserve V's heap so no UEFI boot services are needed after EBS.
	C.aegis_vheap_init(alloc_pages(64), 64 * page_size)

	// 0. Authenticated boot policy: if an enrolled manifest digest is pinned
	// into this PE, require Secure Boot and verify the canonical manifest and
	// kernel SHA-256 before loading any code.
	authenticated := !core.manifest_is_zero_hash(&enrolled_sha256)
	mut manifest := core.Manifest{}
	mut cmdline_addr := u64(&msg_empty_cmdline[0]) + hhdm_offset
	if authenticated {
		$if !aegis_verified_local {
			if C.aegis_secure_boot_active() == 0 {
				C.aegis_fail(0x40, 0)
			}
		}
		mut mft_size := u64(0)
		mft_addr := C.aegis_boot_read_file(unsafe { &manifest_path[0] }, &mft_size)
		if mft_addr == 0 || !core.parse_manifest(unsafe { &u8(mft_addr) }, mft_size, mut &manifest) {
			C.aegis_fail(0x41, mft_size)
		}
		if !core.sha256_eq(&manifest.digest, &enrolled_sha256) {
			C.aegis_fail(0x42, 0)
		}
		// Anti-rollback: the signed boot_version must be >= the TPM NV monotonic
		// version. The OS bless service advances the NV counter once per upgrade.
		mut nv_version := u64(0)
		mut nv_st := C.aegis_tpm_nv_version(&nv_version)
		if nv_st != 0 && nv_st != 0x8000000000000003 {
			C.aegis_fail(0x47, nv_st)
		}
		if manifest.boot_version < nv_version {
			C.aegis_fail(0x46, manifest.boot_version)
		}
		// The enrolled digest covers the cmdline bytes appended to the header.
		cmdline_addr = mft_addr + core.manifest_size + hhdm_offset
		C.aegis_write64(mft_addr + core.manifest_size + u64(manifest.cmdline_len), 0)
		puts(unsafe { &msg_auth[0] }, 11)
	}

	// Query GOP early so signed addons receive framebuffer geometry and the
	// framebuffer can be mapped write-combining (PAT5=WC) in both windows.
	mut fb_base := u64(0)
	mut fb_size := u64(0)
	mut fb_width := u32(0)
	mut fb_height := u32(0)
	mut fb_pitch := u32(0)
	mut fb_bpp := u16(0)
	mut fb_masks := [6]u8{}
	fb_ok := C.aegis_gop_framebuffer(&fb_base, &fb_size, &fb_width, &fb_height,
		&fb_pitch, &fb_bpp, unsafe { &fb_masks[0] })

	// Authenticated addon path: the signed manifest pins the addon PE SHA-256,
	// and LoadImage/StartImage delegate Authenticode verification to firmware.
	// The addon receives only the narrow versioned API (payload slot selection).
	mut selected_slot := u64(0)
	mut addon_ran := false
	if authenticated && (manifest.flags & core.manifest_flag_allow_addon) != 0 {
		mut addon_size := u64(0)
		addon_addr := C.aegis_boot_read_file(unsafe { &addon_path[0] }, &addon_size)
		if addon_addr == 0 || addon_size == 0 {
			C.aegis_fail(0x48, 0)
		}
		mut addon_hash := [32]u8{}
		if !core.sha256_sum(unsafe { &u8(addon_addr) }, addon_size, &addon_hash)
			|| !core.sha256_eq(&addon_hash, &manifest.addon_digest) {
			C.aegis_fail(0x49, addon_size)
		}
		mut slot := u64(0)
		addon_st := C.aegis_addon_run(addon_addr, addon_size, hhdm_offset, 1,
			fb_base, fb_width, fb_height, fb_pitch, fb_bpp, &slot)
		if addon_st != 0 {
			C.aegis_fail(0x4a, addon_st)
		}
		selected_slot = slot
		addon_ran = true
	}

	// Optional firmware-verified chainload for other OSes (BLS/chainload path).
	// In authenticated mode it is permitted only by signed manifest policy;
	// LoadImage/StartImage delegate Authenticode verification to the firmware.
	mut chainload_allowed := !authenticated || (manifest.flags & core.manifest_flag_allow_chainload) != 0
	if authenticated && addon_ran {
		chainload_allowed = chainload_allowed && selected_slot == 1
	}
	if chainload_allowed {
		mut chain_st := C.aegis_boot_chainload(unsafe { &chain_path[0] })
		if chain_st == 0 {
			wait_forever()
		}
		if chain_st != 0x800000000000000e { // EFI_NOT_FOUND -> normal kernel path
			C.aegis_fail(0x50, chain_st)
		}
	}

	// Developer-mode BLS/UKI discovery. Authenticated mode never reads a text
	// config or an unsigned directory entry; only the signed manifest can select
	// payloads there. Discovered UKIs still go through firmware LoadImage.
	mut bls_options := [core.bls_opt_cap]u8{}
	mut bls_options_len := u64(0)
	if !authenticated {
		mut names := [512]u8{} // 8 slots x 64 bytes
		mut lens := [8]u32{}
		uki_count := C.aegis_enum_dir(unsafe { &uki_dir_path[0] }, unsafe { &names[0] },
			64, unsafe { &lens[0] }, 8)
		for i := u64(0); i < uki_count; i++ {
			base := i * 64
			nlen := u64(unsafe { lens[i] })
			if !ascii_ends_with_ci(unsafe { &names[0] }, base, nlen, unsafe { &suffix_efi[0] }, 4) {
				continue
			}
			mut uki_path := [128]u8{}
			mut pos := u64(0)
			p1 := append_fixed(mut &uki_path, mut &pos, unsafe { &uki_dir_path[0] }, u64(uki_dir_path.len - 1), false)
			p2 := append_fixed(mut &uki_path, mut &pos, unsafe { &names[base] }, nlen, true)
			if !p1 || !p2 {
				continue
			}
			mut st := C.aegis_boot_chainload(unsafe { &uki_path[0] })
			if st == 0 {
				wait_forever()
			}
			if st != 0x800000000000000e {
				C.aegis_fail(0x51, st)
			}
		}
		// BLS fixed-width boot counting: skip exhausted A/B assessment entries.
		mut bls_count := C.aegis_enum_dir(unsafe { &bls_dir_path[0] }, unsafe { &names[0] },
			64, unsafe { &lens[0] }, 8)
		for i := u64(0); i < bls_count; i++ {
			mut c := core.BlsCounter{}
			if core.parse_bls_counter(unsafe { &names[i * 64] }, u64(unsafe { lens[i] }), mut &c)
				&& core.bls_exhausted(&c) {
				continue
			}
		}
		// BLS Type #1 config: parse the first non-exhausted \loader\entries\*.conf
		// to obtain its signed-out-of-band cmdline options (developer mode only).
		bls_count = C.aegis_enum_dir(unsafe { &bls_entries_path[0] }, unsafe { &names[0] },
			64, unsafe { &lens[0] }, 8)
		for i := u64(0); i < bls_count; i++ {
			base := i * 64
			nlen := u64(unsafe { lens[i] })
			if !ascii_ends_with_ci(unsafe { &names[0] }, base, nlen, unsafe { &suffix_conf[0] }, 5) {
				continue
			}
			mut c := core.BlsCounter{}
			if core.parse_bls_counter(unsafe { &names[base] }, nlen, mut &c) && core.bls_exhausted(&c) {
				continue
			}
			mut conf_path := [128]u8{}
			mut pos := u64(0)
			p1 := append_fixed(mut &conf_path, mut &pos, unsafe { &bls_entries_path[0] }, u64(bls_entries_path.len - 1), false)
			p2 := append_fixed(mut &conf_path, mut &pos, unsafe { &names[base] }, nlen, true)
			if !p1 || !p2 {
				continue
			}
			mut conf_size := u64(0)
			conf_addr := C.aegis_boot_read_optional(unsafe { &conf_path[0] }, &conf_size)
			if conf_addr == 0 || conf_size > core.bls_max_config_len {
				continue
			}
			mut cfg := core.BlsConfig{}
			if core.parse_bls_config(unsafe { &u8(conf_addr) }, conf_size, mut &cfg) {
				bls_options_len = u64(cfg.options_len)
				for k := u64(0); k < bls_options_len; k++ {
					bls_options[k] = cfg.options[k]
				}
				bls_options[bls_options_len] = 0
				break
			}
		}
	}

	// 1. Load the kernel ELF from the ESP via UEFI Simple File System Protocol.
	// Developer mode also accepts a Multiboot2 kernel at \mb2.elf, gated by a
	// valid Multiboot2 header; authenticated mode only loads the manifest kernel.
	mut mb2_mode := false
	mut file_size := u64(0)
	mut file_addr := u64(0)
	$if !aegis_arm64 ? {
		if !authenticated {
			file_addr = C.aegis_boot_read_optional(unsafe { &mb2_path[0] }, &file_size)
			if file_addr != 0 {
				mb2_mode = core.has_mb2_header(unsafe { &u8(file_addr) }, file_size)
			}
		}
	}
	if file_addr == 0 {
		file_addr = C.aegis_boot_read_file(unsafe { &kernel_path[0] }, &file_size)
	}
	if file_addr == 0 {
		C.aegis_fail(0x10, 0)
	}
	mut kd := [32]u8{}
	if !core.sha256_sum(unsafe { &u8(file_addr) }, file_size, &kd) {
		C.aegis_fail(0x43, file_size)
	}
	if authenticated {
		if file_size != manifest.kernel_size || !core.sha256_eq(&kd, &manifest.kernel_hash) {
			C.aegis_fail(0x44, file_size)
		}
	}

	// Measured boot: extend PCR 11 with manifest and kernel digests in canonical
	// order (EV_IPL, UAPI.5/UAPI.7). Best-effort without a TPM unless policy requires it.
	st_m := C.aegis_tpm_measure(11, u64(&manifest.digest[0]), 32, unsafe { &desc_manifest[0] })
	st_k := C.aegis_tpm_measure(11, u64(&kd[0]), 32, unsafe { &desc_kernel[0] })
	if authenticated && (manifest.flags & core.manifest_flag_require_tpm) != 0 {
		// Fail closed unless both PCR 11 extensions succeeded (EFI_SUCCESS).
		if st_m != 0 || st_k != 0 {
			C.aegis_fail(0x45, st_m)
		}
	}
	mut elf := core.Elf64Info{}
	if !core.parse_elf64_header(unsafe { &u8(file_addr) }, file_size, &elf) {
		C.aegis_fail(0x11, file_size)
	}
	mut min_vaddr := u64(0)
	mut max_vaddr := u64(0)
	if !core.elf64_load_bounds(unsafe { &u8(file_addr) }, file_size, &elf, &min_vaddr, &max_vaddr) {
		C.aegis_fail(0x12, 0)
	}
	kernel_size := core.align_up(max_vaddr - min_vaddr, page_size)
	kernel_pages := kernel_size / page_size
	if kernel_pages > max_kernel_pages {
		C.aegis_fail(0x13, kernel_pages)
	}
	mut kbase := u64(0)
	$if aegis_arm64 ? {
		// 2 MiB-aligned physical base so the kernel can be mapped with a
		// single level-2 block descriptor (with slack for alignment).
		raw_kbase := alloc_pages(kernel_pages + 1024)
		if raw_kbase == 0 {
			C.aegis_fail(0x1d, kernel_pages)
		}
		kbase = core.align_up(raw_kbase, 2 * 1024 * 1024)
	} $else {
		kbase = alloc_pages(kernel_pages + 2)
	}
	if kbase == 0 {
		C.aegis_fail(0x1d, kernel_pages)
	}
	puts(unsafe { &msg_loaded[0] }, 17)

	// 2. Copy PT_LOAD segments and zero their BSS tails.
	mut segs := [max_segs]Seg{}
	mut seg_count := u64(0)
	for i := u16(0); i < elf.phnum; i++ {
		mut ph := core.Elf64Phdr{}
		if !core.read_elf64_phdr(unsafe { &u8(file_addr) }, file_size, &elf, i, &ph) {
			C.aegis_fail(0x14, u64(i))
		}
		if ph.p_type != core.pt_load || ph.p_memsz == 0 {
			continue
		}
		if seg_count >= max_segs || ph.p_vaddr < min_vaddr || ph.p_offset > file_size || ph.p_filesz > file_size - ph.p_offset {
			C.aegis_fail(0x15, u64(i))
		}
		dst := kbase + (ph.p_vaddr - min_vaddr)
		if ph.p_filesz > 0 {
			C.aegis_copy(dst, file_addr + ph.p_offset, ph.p_filesz)
		}
		if ph.p_memsz > ph.p_filesz {
			C.aegis_zero(dst + ph.p_filesz, ph.p_memsz - ph.p_filesz)
		}
		unsafe {
			segs[seg_count] = Seg{
				virt:  ph.p_vaddr
				phys:  dst
				size:  ph.p_memsz
				flags: ph.p_flags
			}
		}
		seg_count++
	}

	// 3. Scan Limine requests in the loaded kernel image.
	mut discovered := [core.max_discovered]core.LimineDiscovered{}
	req_count := core.scan_limine_requests(unsafe { &u8(file_addr) }, file_size, mut &discovered)
	if req_count < 0 || (!mb2_mode && req_count == 0) {
		C.aegis_fail(0x16, u64(req_count))
	}
	mut requested_stack_size := u64(65536)
	mut handoff_entry := elf.entry
	for i := 0; i < req_count; i++ {
		d := unsafe { discovered[i] }
		req_phys := file_offset_to_phys(unsafe { &u8(file_addr) }, file_size, &elf, kbase, min_vaddr, d.off)
		if req_phys == 0 {
			C.aegis_fail(0x19, d.off)
		}
		if d.kind == core.req_stack_size {
			requested_stack_size = C.aegis_read64(req_phys + 48)
		} else if d.kind == core.req_entry_point {
			override := C.aegis_read64(req_phys + 48)
			if override >= min_vaddr && override < max_vaddr {
				handoff_entry = override
			}
		}
	}
	if requested_stack_size < 65536 {
		requested_stack_size = 65536
	}
	if requested_stack_size > 1024 * 1024 {
		requested_stack_size = 1024 * 1024
	}

	// 4. Get the EFI memory map for HHDM sizing and later Limine conversion.
	mut map_size := u64(65536)
	mut map_buf := alloc_pool(map_size)
	mut map_key := u64(0)
	mut desc_size := u64(0)
	mut desc_version := u32(0)
	mut ram_end := u64(0)
	mut mmio_bases := [max_mmio]u64{}
	mut mmio_sizes := [max_mmio]u64{}
	mut mmio_count := u64(0)
	for attempt := 0; attempt < 4; attempt++ {
		mut st := C.aegis_boot_get_memmap(&map_size, unsafe { &u8(map_buf) }, &map_key, &desc_size, &desc_version)
		if st == 0 {
			break
		}
		if st == 5 { // EFI_BUFFER_TOO_SMALL
			map_size += 65536
			map_buf = alloc_pool(map_size)
			continue
		}
		C.aegis_fail(0x17, st)
	}
	if desc_size < 40 {
		C.aegis_fail(0x18, desc_size)
	}
	map_count := map_size / desc_size
	for i := u64(0); i < map_count; i++ {
		desc := map_buf + i * desc_size
		raw_type := u32(C.aegis_read64(desc) & 0xffffffff)
		base := C.aegis_read64(desc + 8)
		size := C.aegis_read64(desc + 24) * page_size
		if raw_type == 11 || raw_type == 12 { // MMIO / MMIO port space
			if mmio_count < max_mmio {
				unsafe {
					mmio_bases[mmio_count] = base
					mmio_sizes[mmio_count] = size
				}
				mmio_count++
			}
			continue
		}
		if raw_type < 1 || raw_type > 7 { // only RAM-bearing EFI types
			continue
		}
		end := base + size
		if end > base && end > ram_end {
			ram_end = end
		}
	}

	// 5. Build page tables: kernel higher-half, HHDM, identity map.
	g_pt_base = alloc_pages(max_pt_pages)
	g_pt_next = 0
	pt_root := pt_alloc() // PML4 on x86_64, level-0 table on aarch64
	kernel_vbase := core.align_up(min_vaddr, page_size)
	$if aegis_arm64 ? {
		// One 2 MiB level-2 block covers the kernel image on aarch64.
		a64_map_2m(pt_root, core.align_down(kernel_vbase, 2 * 1024 * 1024), kbase, 0)
	} $else {
		mut vaddr := kernel_vbase
		kernel_virt_end := core.align_up(max_vaddr, page_size)
		for vaddr < kernel_virt_end {
			phys := kbase + (vaddr - kernel_vbase)
			flags := segment_flags(&segs, seg_count, vaddr)
			if flags != 0 {
				writable := (flags & core.pf_w) != 0
				executable := (flags & core.pf_x) != 0 && !writable // W^X
				map_4k(pt_root, vaddr, phys, writable, executable)
			}
			vaddr += page_size
		}
	}
	// Limine base rev 2 HHDM covers low MMIO (e.g. LAPIC at 0xfee00000)
	// as well as RAM, so map the full low 4 GiB plus all RAM at HHDM.
	mut paddr := u64(0)
	mut hhdm_end := core.align_up(ram_end, 2 * 1024 * 1024)
	if hhdm_end < 0x100000000 {
		hhdm_end = 0x100000000
	}
	for paddr < hhdm_end {
		$if aegis_arm64 ? {
			// Device-nGnRnE (MAIR Attr1) for MMIO so UART/controller
			// accesses are never trapped in the data cache.
			mut attr := u64(0) // Normal WB
			if is_mmio_range(paddr, 2 * 1024 * 1024, mut &mmio_bases, mut &mmio_sizes, mmio_count) {
				attr = 1
			}
			a64_map_2m(pt_root, hhdm_offset + paddr, paddr, attr)
			a64_map_2m(pt_root, paddr, paddr, attr)
		} $else {
			// Default PAT MSR: PAT2=UC- (PCD), PAT5=WC (PCD+PAT).
			mut cache_flags := u64(0) // WB
			if is_mmio_range(paddr, 2 * 1024 * 1024, mut &mmio_bases, mut &mmio_sizes, mmio_count) || paddr == 0xfee00000 {
				cache_flags = core.page_pcd // UC- for MMIO/LAPIC
			} else if fb_ok == 1 && paddr < fb_base + fb_size && paddr + 2 * 1024 * 1024 > fb_base {
				cache_flags = core.page_pcd | core.page_pat_2m // WC for framebuffer
			}
			map_2m(pt_root, hhdm_offset + paddr, paddr, cache_flags)
			map_2m(pt_root, paddr, paddr, cache_flags) // identity map
		}
		paddr += 2 * 1024 * 1024
	}

	// 6. Prepare Limine responses in bootloader-reclaimable pool memory.
	hhdm_resp := alloc_pool(16)
	C.aegis_write64(hhdm_resp, 0)
	C.aegis_write64(hhdm_resp + 8, hhdm_offset)

	memmap_resp := alloc_pool(24)
	memmap_entries := alloc_pool(max_entries * 24)
	memmap_ptrs := alloc_pool(max_entries * 8)

	bsp_id := u64(C.aegis_bsp_lapic_id())
	mut apic_ids := [core.max_cpus]u32{}
	mut ap_count := u64(0)
	discover_aps(bsp_id, mut &apic_ids, mut &ap_count)
	cpu_count := 1 + ap_count
	mut smp_resp_bytes := u64(32)
	$if aegis_arm64 ? {
		smp_resp_bytes = 40
	}
	smp_resp := alloc_pool(smp_resp_bytes)
	smp_cpus := alloc_pool(cpu_count * 8) // array of pointers to limine_smp_info
	mut info_stride := u64(32)
	$if aegis_arm64 ? {
		info_stride = 40 // aarch64 limine_smp_info: processor_id, gic_iface_no, mpidr, reserved, goto_address, extra_argument
	}
	smp_infos := alloc_pool(cpu_count * info_stride)
	mut info_goto_ptrs := [core.max_cpus]u64{}
	C.aegis_write64(smp_resp, 0) // revision
	C.aegis_write64(smp_resp + 8, 0) // flags
	$if aegis_arm64 ? {
		C.aegis_write64(smp_resp + 16, bsp_id) // bsp_mpidr (u64)
		C.aegis_write64(smp_resp + 24, cpu_count)
		C.aegis_write64(smp_resp + 32, smp_cpus + hhdm_offset)
	} $else {
		C.aegis_write64(smp_resp + 12, bsp_id) // bsp_lapic_id (u32)
		C.aegis_write64(smp_resp + 16, cpu_count)
		C.aegis_write64(smp_resp + 24, smp_cpus + hhdm_offset)
	}
	for i := u64(0); i < cpu_count; i++ {
		info := smp_infos + i * info_stride
		C.aegis_write64(smp_cpus + i * 8, info + hhdm_offset)
		C.aegis_write64(info, i) // processor_id (ACPI UID approximation)
		$if aegis_arm64 ? {
			C.aegis_write64(info + 8, if i == 0 { bsp_id } else { u64(unsafe { apic_ids[i - 1] }) }) // mpidr
			C.aegis_write64(info + 24, 0) // goto_address = 0
			C.aegis_write64(info + 32, 0) // extra_argument
			if i > 0 {
				unsafe {
					info_goto_ptrs[i - 1] = info + 24 + hhdm_offset
				}
			}
		} $else {
			C.aegis_write64(info + 4, if i == 0 { bsp_id } else { u64(unsafe { apic_ids[i - 1] }) }) // lapic_id
			C.aegis_write64(info + 16, 0) // goto_address = 0
			C.aegis_write64(info + 24, 0) // extra_argument
			if i > 0 {
				unsafe {
					info_goto_ptrs[i - 1] = info + 16 + hhdm_offset
				}
			}
		}
	}

	info_resp := alloc_pool(24)
	C.aegis_write64(info_resp, 0)
	C.aegis_write64(info_resp + 8, u64(&msg_aegis_name[0]) + hhdm_offset)
	C.aegis_write64(info_resp + 16, u64(&msg_aegis_ver[0]) + hhdm_offset)

	fw_resp := alloc_pool(16)
	C.aegis_write64(fw_resp, 0)
	C.aegis_write64(fw_resp + 8, 2) // UEFI

	exec_addr_resp := alloc_pool(24)
	C.aegis_write64(exec_addr_resp, 0)
	C.aegis_write64(exec_addr_resp + 8, kbase)
	C.aegis_write64(exec_addr_resp + 16, min_vaddr)

	cmdline_resp := alloc_pool(16)
	C.aegis_write64(cmdline_resp, 0)
	C.aegis_write64(cmdline_resp + 8, cmdline_addr)

	efi_st_resp := alloc_pool(16)
	C.aegis_write64(efi_st_resp, 0)
	C.aegis_write64(efi_st_resp + 8, u64(system_table) + hhdm_offset)

	efi_memmap_resp := alloc_pool(40) // filled after the final GetMemoryMap
	C.aegis_write64(efi_memmap_resp, 0)

	kfile_resp := alloc_pool(16)
	kfile := alloc_pool(112) // struct limine_file (112 bytes incl. three UUIDs)
	C.aegis_zero(kfile, 112)
	C.aegis_write64(kfile_resp, 0)
	C.aegis_write64(kfile_resp + 8, kfile + hhdm_offset)
	C.aegis_write64(kfile + 8, kbase + hhdm_offset)
	C.aegis_write64(kfile + 16, file_size)
	C.aegis_write64(kfile + 24, u64(&kernel_path[0]) + hhdm_offset)
	C.aegis_write64(kfile + 32, cmdline_addr)

	stack_resp := alloc_pool(16)
	C.aegis_write64(stack_resp, 0)
	entry_resp := alloc_pool(16)
	C.aegis_write64(entry_resp, 0)
	boot_time_resp := alloc_pool(16)
	C.aegis_write64(boot_time_resp, 0)
	C.aegis_write64(boot_time_resp + 8, u64(C.aegis_boot_unix_time()))

	rsdp_resp := alloc_pool(16)
	C.aegis_write64(rsdp_resp, 0)
	rsdp := C.aegis_find_config_table(unsafe { &guid_acpi2[0] })
	if rsdp != 0 {
		C.aegis_write64(rsdp_resp + 8, rsdp + hhdm_offset)
	}

	smbios_resp := alloc_pool(24)
	C.aegis_write64(smbios_resp, 0)
	smbios2 := C.aegis_find_config_table(unsafe { &guid_smbios2[0] })
	smbios3 := C.aegis_find_config_table(unsafe { &guid_smbios3[0] })
	if smbios2 != 0 {
		C.aegis_write64(smbios_resp + 8, smbios2 + hhdm_offset)
	}
	if smbios3 != 0 {
		C.aegis_write64(smbios_resp + 16, smbios3 + hhdm_offset)
	}

	paging_resp := alloc_pool(24)
	C.aegis_write64(paging_resp, 0)
	C.aegis_write64(paging_resp + 8, 0) // 4-level paging
	C.aegis_write64(paging_resp + 16, 0)

	fb_resp := alloc_pool(24) // revision, framebuffer_count, framebuffers
	fb_ptrs := alloc_pool(8)
	fb := alloc_pool(80) // struct limine_framebuffer (rev 0)
	C.aegis_write64(fb_resp, 0)
	C.aegis_write64(fb_resp + 8, 1)
	C.aegis_write64(fb_resp + 16, fb_ptrs + hhdm_offset)
	C.aegis_write64(fb_ptrs, fb + hhdm_offset)
	if fb_ok == 1 {
		// struct limine_framebuffer: address@0, width@8, height@16, pitch@24,
		// bpp@32(u16), memory_model@34(RGB=1), masks@35..40, edid_size@48,
		// edid@56, mode_count@64, modes@72.
		C.aegis_write64(fb, fb_base + hhdm_offset)
		C.aegis_write64(fb + 8, u64(fb_width))
		C.aegis_write64(fb + 16, u64(fb_height))
		C.aegis_write64(fb + 24, u64(fb_pitch))
		C.aegis_write64(fb + 32, u64(fb_bpp) | u64(1) << 16)
		C.aegis_copy(fb + 35, u64(&fb_masks[0]), 6) // red/green/blue size+shift
		C.aegis_write64(fb + 48, 0) // edid_size
		C.aegis_write64(fb + 56, 0) // edid
		C.aegis_write64(fb + 64, 0) // mode_count
		C.aegis_write64(fb + 72, 0) // modes
	} else {
		C.aegis_write64(fb_resp + 8, 0)
	}

	// Patch kernel request structs with HHDM response pointers.
	for i := 0; i < req_count; i++ {
		unsafe {
			d := &discovered[i]
			req_phys := file_offset_to_phys(&u8(file_addr), file_size, &elf, kbase, min_vaddr, d.off)
			if req_phys == 0 {
				C.aegis_fail(0x19, d.off)
			}
			if d.kind == core.req_base_rev {
				// Only acknowledge base revisions <= 2 (Aegis/Limine rev 2);
				// leave higher revisions untouched so the kernel detects it.
				if C.aegis_read64(req_phys + 16) <= 2 {
					C.aegis_write64(req_phys + 16, 0)
				}
				continue
			}
			mut resp := u64(0)
			if d.kind == core.req_memmap {
				resp = memmap_resp
			} else if d.kind == core.req_hhdm {
				resp = hhdm_resp
			} else if d.kind == core.req_smp {
				resp = smp_resp
			} else if d.kind == core.req_bootloader_info {
				resp = info_resp
			} else if d.kind == core.req_firmware_type {
				resp = fw_resp
			} else if d.kind == core.req_executable_address {
				resp = exec_addr_resp
			} else if d.kind == core.req_cmdline {
				resp = cmdline_resp
			} else if d.kind == core.req_efi_system_table {
				resp = efi_st_resp
			} else if d.kind == core.req_efi_memmap {
				resp = efi_memmap_resp
			} else if d.kind == core.req_kernel_file {
				resp = kfile_resp
			} else if d.kind == core.req_stack_size {
				resp = stack_resp
			} else if d.kind == core.req_entry_point {
				resp = entry_resp
			} else if d.kind == core.req_date_at_boot {
				resp = boot_time_resp
			} else if d.kind == core.req_rsdp {
				resp = rsdp_resp
			} else if d.kind == core.req_smbios {
				resp = smbios_resp
			} else if d.kind == core.req_paging_mode {
				resp = paging_resp
			} else if d.kind == core.req_framebuffer {
				resp = fb_resp
			}
			if resp != 0 {
				C.aegis_write64(req_phys + 40, resp + hhdm_offset)
			}
		}
	}

	// Allocate dedicated Limine stacks from bootloader-reclaimable pages:
	// one for the BSP, one per brought-up AP.
	stack_count := 1 + ap_count
	stack_pages := (requested_stack_size * stack_count + page_size - 1) / page_size
	stack_base := alloc_pages(stack_pages)
	if stack_base == 0 {
		C.aegis_fail(0x1c, stack_pages)
	}
	stack_top := (stack_base + requested_stack_size) & ~u64(15)
	mut mb2_buf := u64(0)
	$if aegis_arm64 ? {
		_ = mb2_buf
	} $else {
		if mb2_mode {
			mb2_buf = alloc_pages(8) // 32 KiB for the Multiboot2 info structure
		}
	}
	$if aegis_arm64 ? {
		if ap_count > 0 {
			C.aegis_smp_start_aps_a64(pt_root, stack_base, requested_stack_size,
				unsafe { &info_goto_ptrs[0] }, unsafe { &apic_ids[0] }, ap_count, hhdm_offset)
		}
	} $else {
		if ap_count > 0 {
			C.aegis_smp_start_aps(pt_root, stack_base, requested_stack_size,
				unsafe { &info_goto_ptrs[0] }, unsafe { &apic_ids[0] }, ap_count, hhdm_offset)
		}
	}

	// 7. Print diagnostics, then refresh the memory map as the very last UEFI
	// call before ExitBootServices (ConOut itself may allocate pool memory).
	puts(unsafe { &msg_handoff[0] }, 14)
	map_size = 65536
	mut final_st := u64(5)
	for attempt := 0; attempt < 4 && final_st == 5; attempt++ {
		final_st = C.aegis_boot_get_memmap(&map_size, unsafe { &u8(map_buf) }, &map_key, &desc_size, &desc_version)
		if final_st == 5 { // EFI_BUFFER_TOO_SMALL: map_buf was too small
			map_size += 65536
			map_buf = alloc_pool(map_size)
			if map_buf == 0 {
				C.aegis_fail(0x1b, map_size)
			}
		}
	}
	if final_st != 0 {
		C.aegis_fail(0x1b, final_st)
	}
	mut exit_st := C.aegis_boot_exit(map_key)
	if exit_st != 0 {
		C.aegis_fail(0x1a, exit_st)
	}

	// 8. Convert the final EFI memory map to Limine entries (no UEFI calls).
	mut entries := [max_entries]MemEntry{}
	mut count := u64(0)
	final_count := map_size / desc_size
	for i := u64(0); i < final_count; i++ {
		desc := map_buf + i * desc_size
		raw_type := u32(C.aegis_read64(desc) & 0xffffffff)
		base := C.aegis_read64(desc + 8)
		size := C.aegis_read64(desc + 24) * page_size
		@type := core.efi_type_to_limine(raw_type, false)
		if base < kbase + kernel_size && base + size > kbase {
			// Split any region overlapping the loaded kernel image so no
			// usable/reclaimable entry overlaps the kernel entry.
			if base < kbase {
				emit_mem_entry(mut &entries, mut &count, base, kbase - base, @type)
			}
			mut tail := base + size
			if tail > kbase + kernel_size {
				emit_mem_entry(mut &entries, mut &count, kbase + kernel_size, tail - (kbase + kernel_size), @type)
			}
			continue
		}
		emit_mem_entry(mut &entries, mut &count, base, size, @type)
	}
	emit_mem_entry(mut &entries, mut &count, kbase, kernel_size, core.memmap_executable_and_modules)
	sort_mem_entries(mut &entries, count)
	for i := u64(0); i < count; i++ {
		unsafe {
			e := entries[i]
			slot := memmap_entries + i * 24
			C.aegis_write64(slot, e.base)
			C.aegis_write64(slot + 8, e.size)
			C.aegis_write64(slot + 16, e.@type)
			C.aegis_write64(memmap_ptrs + i * 8, slot + hhdm_offset)
		}
	}
	C.aegis_write64(memmap_resp + 8, count)
	C.aegis_write64(memmap_resp + 16, memmap_ptrs + hhdm_offset)
	C.aegis_write64(efi_memmap_resp + 8, map_buf + hhdm_offset)
	C.aegis_write64(efi_memmap_resp + 16, map_size)
	C.aegis_write64(efi_memmap_resp + 24, desc_size)
	C.aegis_write64(efi_memmap_resp + 32, u64(desc_version))

	// 9. Quiesce firmware interrupts and jump to the kernel.
	C.aegis_quiesce_interrupts()
	$if aegis_arm64 ? {
		C.aegis_enter_kernel_a64(handoff_entry, pt_root, stack_top)
	} $else {
		$if !aegis_arm64 ? {
			if mb2_mode {
				// build_mb2_info runs before CR3 is switched to our page tables,
				// so the identity-mapped physical cmdline pointer is used here.
				mut cmd_ptr := unsafe { &msg_empty_cmdline[0] }
				if bls_options_len > 0 {
					cmd_ptr = unsafe { &bls_options[0] }
				}
				mb2_total := build_mb2_info(unsafe { &u8(mb2_buf) }, 8 * page_size,
					&entries, count, cmd_ptr)
				if mb2_total == 0 {
					C.aegis_fail(0x4f, 0)
				}
				C.aegis_enter_mb2(handoff_entry, pt_root, stack_top, mb2_buf)
			}
		}
		C.aegis_enter_kernel_hhdm(handoff_entry, pt_root, hhdm_offset, stack_top)
	}
	wait_forever()
	return 0
}
