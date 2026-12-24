// SPDX-License-Identifier: MIT
module core

fn test_madt_apic_discovery() {
	// MADT header (36) + Local APIC Address/Flags (8) + Type 0 (8)
	// + Type 0 disabled (8) + Type 9 (16)
	mut madt := []u8{len: 76}
	madt[0] = `A`
	madt[1] = `P`
	madt[2] = `I`
	madt[3] = `C`
	madt[4] = u8(madt.len)
	madt[8] = 2 // revision
	madt[44] = 0 // Type 0 Local APIC
	madt[45] = 8
	madt[46] = 0 // ACPI UID
	madt[47] = 0 // APIC ID 0 (BSP)
	madt[48] = 1 // enabled + online-capable
	madt[52] = 0 // Type 0 Local APIC
	madt[53] = 8
	madt[55] = 3 // APIC ID 3
	madt[56] = 0 // disabled
	madt[60] = 9 // Type 9 Local x2APIC
	madt[61] = 16
	madt[64] = 1 // enabled
	madt[72] = 5 // x2APIC ID 5

	mut ids := [max_cpus]u32{}
	mut count := u64(0)
	assert parse_madt_apics(unsafe { &madt[0] }, u64(madt.len), mut &ids, mut &count)
	assert count == 2
	assert ids[0] == 0
	assert ids[1] == 5

	// Truncated and malformed tables are rejected.
	assert !parse_madt_apics(unsafe { &madt[0] }, 10, mut &ids, mut &count)
	madt[45] = 1 // entry_len < 2
	assert !parse_madt_apics(unsafe { &madt[0] }, u64(madt.len), mut &ids, mut &count)
	assert table_signature(unsafe { &madt[0] }, u64(madt.len)) == u64(`A`) | u64(`P`) << 8 | u64(`I`) << 16 | u64(`C`) << 24
}

fn test_madt_gicc_mpidr_discovery() {
	// MADT header (36) + 8 reserved + GICC (80 bytes, ACPI 6.2+) + GICC (16, legacy)
	mut madt := []u8{len: 44 + 80 + 16}
	madt[0] = `A`
	madt[1] = `P`
	madt[2] = `I`
	madt[3] = `C`
	madt[4] = u8(madt.len)
	madt[44] = 11 // GICC
	madt[45] = 80
	madt[44 + 12] = 1 // enabled
	madt[44 + 72] = 2 // Aff0=2
	madt[44 + 73] = 1 // Aff1=1 (MPIDR bits 15:8)
	madt[44 + 80] = 11 // legacy GICC without arm_mpidr
	madt[44 + 80 + 1] = 16
	madt[44 + 80 + 8] = 3 // UID = MPIDR
	madt[44 + 80 + 12] = 1 // enabled

	mut ids := [max_cpus]u32{}
	mut count := u64(0)
	assert parse_madt_gicc(unsafe { &madt[0] }, u64(madt.len), mut &ids, mut &count)
	assert count == 2
	assert ids[0] == 0x102
	assert ids[1] == 3
	assert !parse_madt_gicc(unsafe { &madt[0] }, 10, mut &ids, mut &count)
}
