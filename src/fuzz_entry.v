// SPDX-License-Identifier: MIT
// Export all core parsers into one C translation unit for ASan/UBSan fuzzing.
$if aegis_fuzz_harness ? {
	import core

	@[export: 'aegis_fuzz_once']
	pub fn fuzz_once(buf &u8, len u64) {
		mut m := core.Manifest{}
		core.parse_manifest(buf, len, mut &m)
		mut e := core.Elf64Info{}
		core.parse_elf64_header(buf, len, &e)
		mut min_va := u64(0)
		mut max_va := u64(0)
		core.elf64_load_bounds(buf, len, &e, &min_va, &max_va)
		mut ph := core.Elf64Phdr{}
		core.read_elf64_phdr(buf, len, &e, 0, &ph)
		mut d := [core.max_discovered]core.LimineDiscovered{}
		core.scan_limine_requests(buf, len, mut &d)
		mut ids := [core.max_cpus]u32{}
		mut cnt := u64(0)
		core.parse_madt_apics(buf, len, mut &ids, mut &cnt)
		core.parse_madt_gicc(buf, len, mut &ids, mut &cnt)
		mut c := core.BlsCounter{}
		core.parse_bls_counter(buf, len, mut &c)
		mut cfg := core.BlsConfig{}
		core.parse_bls_config(buf, len, mut &cfg)
		core.has_mb2_header(buf, len)
		mut digest := [32]u8{}
		core.sha256_sum(buf, len, &digest)
	}
}
