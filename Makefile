# SPDX-License-Identifier: MIT
# Run from WSL: invokes Windows V for codegen/tests and LLVM 18 for UEFI PE linking.
V ?= /mnt/c/Users/MR/v-0.5.2-release/v.exe
BUILD_TOOL := $(shell wslpath -w tools/build.v)
CORE_DIR := $(shell wslpath -w src/core)

.PHONY: all test clean fmt

all:
	"$(V)" run "$(BUILD_TOOL)"

test: all
	"$(V)" run "$(BUILD_TOOL)" --test
	"$(V)" test "$(CORE_DIR)"

fmt:
	"$(V)" fmt -w "$(shell wslpath -w src)" "$(shell wslpath -w tools)"

clean:
	rm -rf build
