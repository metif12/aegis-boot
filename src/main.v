// SPDX-License-Identifier: MIT
module main

import core

fn C.aegis_puts_ascii(text &u8, len u64)
fn C.aegis_boot_alloc_pages(pages u64) u64
fn C.aegis_boot_alloc_pool(bytes u64) u64
fn C.aegis_boot_get_memmap(size &u64, map voidptr, map_key &u64, desc_size &u64, desc_version &u32) u64
fn C.aegis_boot_exit(map_key u64) u64
fn C.aegis_boot_read_file(path &u8, size &u64) u64
fn C.aegis_enter_kernel_hhdm(entry u64, cr3 u64, hhdm u64)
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
fn C.aegis_tpm_measure(pcr u32, data_addr u64, data_len u64, description &u8) u64

const hhdm_offset = u64(0xffff800000000000)
const page_size = u64(4096)
const max_pt_pages = 128
const max_entries = 512
const max_segs = 16
const max_kernel_pages = 16384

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

fn map_2m(pml4 u64, vaddr u64, phys u64) {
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
	C.aegis_write64(pd + core.pd_index(vaddr) * 8, core.entry_2m(phys, true))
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
	return core.pf_r | core.pf_w | core.pf_x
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
		puts(unsafe { &msg_auth[0] }, 11)
	}

	// Optional firmware-verified chainload for other OSes (BLS/chainload path).
	// In authenticated mode it is permitted only by signed manifest policy;
	// LoadImage/StartImage delegate Authenticode verification to the firmware.
	if !authenticated || (manifest.flags & core.manifest_flag_allow_chainload) != 0 {
		mut chain_st := C.aegis_boot_chainload(unsafe { &chain_path[0] })
		if chain_st == 0 {
			wait_forever()
		}
		if chain_st != 0x800000000000000e { // EFI_NOT_FOUND -> normal kernel path
			C.aegis_fail(0x50, chain_st)
		}
	}

	// 1. Load the kernel ELF from the ESP via UEFI Simple File System Protocol.
	mut file_size := u64(0)
	file_addr := C.aegis_boot_read_file(unsafe { &kernel_path[0] }, &file_size)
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
	mut st_m := C.aegis_tpm_measure(11, u64(&manifest.digest[0]), 32, unsafe { &desc_manifest[0] })
	mut st_k := C.aegis_tpm_measure(11, u64(&kd[0]), 32, unsafe { &desc_kernel[0] })
	if authenticated && (manifest.flags & core.manifest_flag_require_tpm) != 0 {
		if st_m == 3 || st_k == 3 || (st_m != 0 && st_m != 0x800000000000000a) || (st_k != 0 && st_k != 0x800000000000000a) {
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
	kbase := alloc_pages(kernel_pages + 2)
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
	if req_count <= 0 {
		C.aegis_fail(0x16, u64(req_count))
	}

	// 4. Get the EFI memory map for HHDM sizing and later Limine conversion.
	mut map_size := u64(65536)
	mut map_buf := alloc_pool(map_size)
	mut map_key := u64(0)
	mut desc_size := u64(0)
	mut desc_version := u32(0)
	mut ram_end := u64(0)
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
		if raw_type < 1 || raw_type > 7 { // only RAM-bearing EFI types
			continue
		}
		base := C.aegis_read64(desc + 8)
		end := base + C.aegis_read64(desc + 24) * page_size
		if end > base && end > ram_end {
			ram_end = end
		}
	}

	// 5. Build x86_64 page tables: kernel higher-half, HHDM, identity map.
	g_pt_base = alloc_pages(max_pt_pages)
	g_pt_next = 0
	pml4 := pt_alloc()
	mut vaddr := core.align_up(min_vaddr, page_size)
	kernel_virt_end := core.align_up(max_vaddr, page_size)
	for vaddr < kernel_virt_end {
		phys := kbase + (vaddr - min_vaddr)
		flags := segment_flags(&segs, seg_count, vaddr)
		map_4k(pml4, vaddr, phys, (flags & core.pf_w) != 0, (flags & core.pf_x) != 0)
		vaddr += page_size
	}
	// Limine base rev 2 HHDM covers low MMIO (e.g. LAPIC at 0xfee00000)
	// as well as RAM, so map the full low 4 GiB plus all RAM at HHDM.
	mut paddr := u64(0)
	mut hhdm_end := core.align_up(ram_end, 2 * 1024 * 1024)
	if hhdm_end < 0x100000000 {
		hhdm_end = 0x100000000
	}
	for paddr < hhdm_end {
		map_2m(pml4, hhdm_offset + paddr, paddr)
		map_2m(pml4, paddr, paddr) // identity map for the handoff trampoline
		paddr += 2 * 1024 * 1024
	}

	// 6. Prepare Limine responses in bootloader-reclaimable pool memory.
	hhdm_resp := alloc_pool(16)
	C.aegis_write64(hhdm_resp, 0)
	C.aegis_write64(hhdm_resp + 8, hhdm_offset)

	memmap_resp := alloc_pool(24)
	memmap_entries := alloc_pool(max_entries * 24)
	memmap_ptrs := alloc_pool(max_entries * 8)

	smp_resp := alloc_pool(32)
	smp_cpus := alloc_pool(8) // array of pointers to limine_smp_info
	smp_info := alloc_pool(32)
	bsp_id := u64(C.aegis_bsp_lapic_id())
	C.aegis_write64(smp_resp, 0) // revision
	C.aegis_write64(smp_resp + 8, 0) // flags
	C.aegis_write64(smp_resp + 12, bsp_id) // bsp_lapic_id (u32)
	C.aegis_write64(smp_resp + 16, 1) // cpu_count
	C.aegis_write64(smp_resp + 24, smp_cpus + hhdm_offset)
	C.aegis_write64(smp_cpus, smp_info + hhdm_offset)
	C.aegis_write64(smp_info, 0) // processor_id
	C.aegis_write64(smp_info + 4, bsp_id) // lapic_id (u32)
	C.aegis_write64(smp_info + 16, 0) // goto_address = 0
	C.aegis_write64(smp_info + 24, 0) // extra_argument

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

	// Patch kernel request structs with HHDM response pointers.
	for i := 0; i < req_count; i++ {
		unsafe {
			d := &discovered[i]
			req_phys := file_offset_to_phys(&u8(file_addr), file_size, &elf, kbase, min_vaddr, d.off)
			if req_phys == 0 {
				C.aegis_fail(0x19, d.off)
			}
			if d.kind == core.req_base_rev {
				C.aegis_write64(req_phys + 16, 0) // base revision 2 supported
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
			}
			if resp != 0 {
				C.aegis_write64(req_phys + 40, resp + hhdm_offset)
			}
		}
	}

	// 7. Print diagnostics, then refresh the memory map as the very last UEFI
	// call before ExitBootServices (ConOut itself may allocate pool memory).
	puts(unsafe { &msg_handoff[0] }, 14)
	map_size = 65536
	mut final_st := C.aegis_boot_get_memmap(&map_size, unsafe { &u8(map_buf) }, &map_key, &desc_size, &desc_version)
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

	// 9. Quiesce firmware interrupts and jump to the kernel.
	C.aegis_quiesce_interrupts()
	C.aegis_enter_kernel_hhdm(elf.entry, pml4, hhdm_offset)
	wait_forever()
	return 0
}
