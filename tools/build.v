// SPDX-License-Identifier: MIT
// Build driver: V codegen -> WSL clang/lld -> UEFI PE -> QEMU/OVMF boot test.
// Run with: v run tools/build.v [--test]
module main

import os

fn run(args []string) !string {
	res := os.exec_opt(args) or {
		return error('command failed (${args[0]}): ${err.msg()}')
	}
	return res.output
}

fn wsl_path(windows_path string) string {
	p := windows_path.replace('\\', '/')
	if p.len > 1 && p[1] == `:` {
		return '/mnt/' + p[..1].to_lower() + p[2..]
	}
	return p
}

fn build() ! {
	root := os.dir(os.dir(os.abs_path(@FILE)))
	os.chdir(root)!
	os.mkdir_all('build')!
	is_windows := root.len > 1 && root[1] == `:`
	wroot := wsl_path(root)
	do_test := '--test' in os.args
	do_enroll := '--enroll' in os.args
	enroll_src := if do_enroll { 'build/enrolled_hash.v' } else { 'tools/enrolled_zero.v' }
	if !os.exists(enroll_src) {
		return error('missing ${enroll_src}; run tools/sign.v first for --enroll')
	}
	os.write_file('src/enrolled_hash.v', os.read_file(enroll_src) or { return err })!

	println('aegis: V codegen -> build/aegis_x64.c + build/aegis_aa64.c')
	mut base_args := [
		@VEXE,
		'-shared',
		'-no-builtin',
		'-no-closures',
		'-enable-globals',
		'-os',
		'vinix',
		'-target-libc-headers',
		'-nofloat',
		'-gc',
		'none',
		'-manualfree',
	]
	if '--verified-local' in os.args {
		base_args << ['-d', 'aegis_verified_local']
	}
	for target in ['x64', 'aa64'] {
		mut args := base_args.clone()
		if target == 'aa64' {
			args << ['-d', 'aegis_arm64']
		}
		args << ['-o', 'build/aegis_${target}.c', 'src']
		codegen := run(args)!
		if codegen.trim_space().len > 0 {
			print(codegen)
		}
	}

	println('aegis: LLVM UEFI link (x86_64 + aarch64)')
	link_cmd := if is_windows {
		['wsl', '-e', 'bash', '${wroot}/tools/llvm_build.sh']
	} else {
		['bash', '${root}/tools/llvm_build.sh']
	}
	output := run(link_cmd)!
	print(output)

	if do_test {
		println('aegis: QEMU/OVMF boot tests')
		for script in ['tools/qemu_x64.sh', 'tools/qemu_aa64.sh'] {
			test_cmd := if is_windows {
				['wsl', '-e', 'bash', '${wroot}/${script}']
			} else {
				['bash', '${root}/${script}']
			}
			test_out := run(test_cmd)!
			print(test_out)
			marker := if script.contains('x64') {
				'X64_LOOM_BOOT_PASS'
			} else {
				'AA64_LOADER_STARTED'
			}
			if !test_out.contains(marker) {
				return error('${script}: missing ${marker}')
			}
		}
		println('aegis: P0 boot tests passed')
	}
}

fn main() {
	build() or {
		eprintln('aegis build failed: ${err.msg()}')
		exit(1)
	}
}
