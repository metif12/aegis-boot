/* SPDX-License-Identifier: MIT
 * Minimal inttypes shim: V's generated C includes it unconditionally, while
 * clang's UEFI resource copy uses #include_next into a hosted libc. */
#ifndef AEGIS_INTTYPES_H
#define AEGIS_INTTYPES_H
#include <stdint.h>
#endif
