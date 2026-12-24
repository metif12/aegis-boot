// SPDX-License-Identifier: MIT
// Deterministic parser fuzzing harness integrated with `v test src/core`.
// Exercises every bounded core parser with random and structured inputs.
module core

struct FuzzRng {
	mut     state u64
}

fn fuzz_next(mut r FuzzRng) u64 {
	r.state ^= r.state << 13
	r.state ^= r.state >> 7
	r.state ^= r.state << 17
	return r.state
}

fn test_parser_fuzz_corpus() {
	mut rng := FuzzRng{ state: 0x9e3779b97f4a7c15 }
	mut buf := []u8{len: 4096}
	mut m := Manifest{}
	mut elf := Elf64Info{}
	mut discovered := [max_discovered]LimineDiscovered{}
	mut digest := [32]u8{}

	for iter := 0; iter < 5000; iter++ {
		len := int(fuzz_next(mut rng) % 512)
		mode := fuzz_next(mut rng) % 4
		for i := 0; i < 4096; i++ {
			buf[i] = u8(fuzz_next(mut rng))
		}
		if mode == 1 || mode == 2 {
			off := int(fuzz_next(mut rng) % u64(if len > 40 { len - 40 } else { 1 }))
			buf[off] = 0x88
			buf[off + 1] = 0xb8
			buf[off + 2] = 0xd3
			buf[off + 3] = 0xdf
			buf[off + 4] = 0x30
			buf[off + 5] = 0xdd
			buf[off + 6] = 0xb1
			buf[off + 7] = 0xc7
		}
		if mode == 2 && len >= 96 {
			buf[0] = `A`
			buf[1] = `E`
			buf[2] = `G`
			buf[3] = `A`
			buf[4] = `M`
			buf[5] = `F`
			buf[6] = `T`
			buf[7] = `1`
			buf[16] = 96
			buf[32] = 1
		}
		if len >= 64 && (fuzz_next(mut rng) & 1) == 0 {
			buf[0] = 0x7f
			buf[1] = `E`
			buf[2] = `L`
			buf[3] = `F`
			buf[4] = 2
			buf[5] = 1
			buf[6] = 1
		}
		src := unsafe { &buf[0] }
		_ := parse_manifest(src, u64(len), mut &m)
		_ := parse_elf64_header(src, u64(len), &elf)
		_ := scan_limine_requests(src, u64(len), mut &discovered)
		_ := sha256_sum(src, u64(len), &digest)
	}
}
