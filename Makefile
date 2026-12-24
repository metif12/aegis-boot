# SPDX-License-Identifier: MIT
# Run from WSL: invokes Windows V for codegen and LLVM 18 for UEFI PE linking.
V ?= /mnt/c/Users/MR/v-0.5.2-release/v.exe
ROOT := $(shell pwd)
WROOT := $(shell sed 's|^/mnt/\([a-z]\)/|\U\1:/|; s|/|\\|g' <<< "$(ROOT)")

.PHONY: all test clean fmt

all:
	"$(V)" run "$(WROOT)\\tools\\build.v"

test: all
	"$(V)" run "$(WROOT)\\tools\\build.v" --test
	"$(V)" test "$(WROOT)\\src\\core"

fmt:
	"$(V)" fmt -w "$(WROOT)\\src" "$(WROOT)\\tools"

clean:
	rm -rf build
