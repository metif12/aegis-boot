#!/bin/bash
cd /mnt/c/Users/MR/Projects/aegis-boot
llvm-readobj --symbols build/entry_x64.o | awk '/Name: g_/{name=$2; getline; val=$2; getline; sec=$2; print name, val, sec}'
