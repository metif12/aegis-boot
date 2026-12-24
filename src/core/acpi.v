// SPDX-License-Identifier: MIT
// Bounded ACPI table/MADT parsers for SMP AP discovery. No allocations.
module core

pub const max_cpus = 16

pub fn table_signature(buf &u8, len u64) u64 {
	if len < 4 {
		return 0
	}
	unsafe {
		return u64(buf[0]) | u64(buf[1]) << 8 | u64(buf[2]) << 16 | u64(buf[3]) << 24
	}
}

pub fn table_length(buf &u8, len u64) u64 {
	if len < 8 {
		return 0
	}
	mut v := u64(0)
	for i := u64(0); i < 4; i++ {
		unsafe {
			v |= u64(buf[4 + i]) << (i * 8)
		}
	}
	return v
}

fn read_u32(buf &u8, len u64, off u64, out &u32) bool {
	return read_le32(buf, len, off, out)
}

// Extract enabled Local APIC IDs from an ACPI MADT ("APIC") table.
// Handles Type 0 (Local APIC) and Type 9 (Local x2APIC) entries.
pub fn parse_madt_apics(buf &u8, len u64, mut out &[max_cpus]u32, mut count &u64) bool {
	unsafe {
		*count = 0
	}
	if len < 8 || table_signature(buf, len) != u64(`A`) | u64(`P`) << 8 | u64(`I`) << 16 | u64(`C`) << 24 {
		return false
	}
	madt_len := table_length(buf, len)
	if madt_len < 44 || madt_len > len {
		return false
	}
	// ACPI MADT: 36-byte header + Local APIC Address (u32) + Flags (u32).
	for off := u64(44); off + 2 <= madt_len; {
		entry_type := unsafe { buf[off] }
		entry_len := u64(unsafe { buf[off + 1] })
		if entry_len < 2 || off + entry_len > madt_len {
			return false
		}
		mut apic_id := u32(0)
		mut enabled := false
		if entry_type == 0 && entry_len >= 8 {
			// Type 0: [2]=ACPI UID, [3]=APIC ID, [4..8]=Flags
			mut flags := u32(0)
			if !read_u32(buf, madt_len, off + 4, &flags) {
				return false
			}
			enabled = (flags & 1) != 0 || (flags & 2) != 0
			apic_id = u32(unsafe { buf[off + 3] })
		} else if entry_type == 9 && entry_len >= 16 {
			// Type 9: [4..8]=Flags, [8..12]=ACPI UID, [12..16]=x2APIC ID
			mut flags := u32(0)
			if !read_u32(buf, madt_len, off + 4, &flags) {
				return false
			}
			enabled = (flags & 1) != 0 || (flags & 2) != 0
			if !read_u32(buf, madt_len, off + 12, &apic_id) {
				return false
			}
		}
		if enabled {
			c := unsafe { *count }
			if c < max_cpus {
				unsafe {
					out[c] = apic_id
					*count = c + 1
				}
			}
		}
		off += entry_len
	}
	return true
}
