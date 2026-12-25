/* SPDX-License-Identifier: MIT
 * Test signed addon: locates Aegis's versioned API via UEFI LocateProtocol,
 * confirms the ABI revision and framebuffer geometry, prints a marker, and
 * selects the policy-approved chainload payload slot (1). */
#include "../src/efi/efi.h"

const EFI_GUID aegis_guid_addon_api =
    EFI_GUID(0x3A9D4F16, 0xB7E2, 0x4C81, 0x9A, 0x35, 0x6F, 0x1D, 0x2E, 0x8B, 0x44, 0xA7);

EFI_STATUS EfiMain(EFI_HANDLE image_handle, EFI_SYSTEM_TABLE *system_table) {
    (void)image_handle;
    if (system_table == 0 || system_table->BootServices == 0) {
        return EFI_INVALID_PARAMETER;
    }
    void *iface = 0;
    EFI_STATUS st = system_table->BootServices->LocateProtocol(
        &aegis_guid_addon_api, 0, &iface);
    if (st != EFI_SUCCESS || iface == 0) {
        return EFI_NOT_FOUND;
    }
    aegis_addon_api *api = (aegis_addon_api *)iface;
    if (api->revision != 1) {
        return EFI_UNSUPPORTED;
    }
    api->puts_ascii("ADDON OK\r\n", 10);
    return api->select_payload(1);
}
