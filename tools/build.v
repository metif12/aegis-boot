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
	wroot := wsl_path(root)
	do_test := '--test' in os.args

	println('aegis: V codegen -> build/aegis.c')
	codegen := run([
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
		'-o',
		'build/aegis.c',
		'src',
	])!
	if codegen.trim_space().len > 0 {
		print(codegen)
	}

	println('aegis: LLVM UEFI link (x86_64 + aarch64)')
	output := run(['wsl', '-e', 'bash', '${wroot}/tools/llvm_build.sh'])!
	print(output)

	if do_test {
		println('aegis: QEMU/OVMF boot tests')
		for script in ['tools/qemu_x64.sh', 'tools/qemu_aa64.sh'] {
			test_out := run(['wsl', '-e', 'bash', '${wroot}/${script}'])!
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
