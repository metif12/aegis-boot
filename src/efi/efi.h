/* SPDX-License-Identifier: MIT */
#ifndef AEGIS_EFI_H
#define AEGIS_EFI_H

#include <stddef.h>
#include <stdint.h>

typedef void *EFI_HANDLE;
typedef uint64_t EFI_STATUS;
typedef uint16_t CHAR16;
typedef uint8_t BOOLEAN;

#define EFI_SUCCESS 0ULL

typedef struct EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL;

struct EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL {
    EFI_STATUS (*Reset)(EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This);
    EFI_STATUS (*OutputString)(EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This,
                               const CHAR16 *String);
    void *TestString;
    void *QueryMode;
    void *SetMode;
    void *SetAttribute;
    void *ClearScreen;
    void *SetCursorPosition;
    void *EnableCursor;
    void *Mode;
};

typedef struct {
    uint64_t Signature;
    uint32_t Revision;
    uint32_t HeaderSize;
    uint32_t CRC32;
    uint32_t Reserved;
} EFI_TABLE_HEADER;

/* Layout from EDK2 MdePkg/Include/Uefi/UefiSpec.h (EFI_SYSTEM_TABLE). */
typedef struct {
    EFI_TABLE_HEADER Hdr;
    CHAR16 *FirmwareVendor;
    uint32_t FirmwareRevision;
    EFI_HANDLE ConsoleInHandle;
    void *ConIn;
    EFI_HANDLE ConsoleOutHandle;
    EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *ConOut;
    EFI_HANDLE StandardErrorHandle;
    EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *StdErr;
    void *RuntimeServices;
    void *BootServices;
    uint64_t NumberOfTableEntries;
    void *ConfigurationTable;
} EFI_SYSTEM_TABLE;

/* Implemented in V (src/main.v). Microsoft x64 / AAPCS64 both pass the first
 * two arguments in registers, so uint64 return + two pointers is ABI-safe. */
uint64_t aegis_main(void *image_handle, EFI_SYSTEM_TABLE *system_table);

/* Provided by the C entry shim for V. */
void aegis_puts_ascii(uint8_t *text, uint64_t length);

#endif
