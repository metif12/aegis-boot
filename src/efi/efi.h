/* SPDX-License-Identifier: MIT
 * Minimal UEFI definitions, matching EDK2 MdePkg/Include/Uefi/UefiSpec.h
 * and the UEFI 2.10 Simple File System / File protocols. */
#ifndef AEGIS_EFI_H
#define AEGIS_EFI_H

#include <stddef.h>
#include <stdint.h>

typedef void *EFI_HANDLE;
typedef void *EFI_EVENT;
typedef uint64_t EFI_STATUS;
typedef uint16_t CHAR16;
typedef uint8_t BOOLEAN;
typedef uint64_t EFI_PHYSICAL_ADDRESS;
typedef uint64_t EFI_VIRTUAL_ADDRESS;
typedef uint64_t EFI_LBA;

#define EFI_SUCCESS 0ULL
#define EFI_LOAD_ERROR 0x8000000000000001ULL
#define EFI_INVALID_PARAMETER 0x8000000000000002ULL
#define EFI_UNSUPPORTED 0x8000000000000003ULL
#define EFI_DEVICE_ERROR 0x8000000000000007ULL
#define EFI_BAD_BUFFER_SIZE 0x8000000000000004ULL
#define EFI_BUFFER_TOO_SMALL 0x8000000000000005ULL
#define EFI_NOT_FOUND 0x800000000000000eULL
#define EFI_ACCESS_DENIED 0x8000000000000015ULL
#define EFI_SECURITY_VIOLATION 0x800000000000001aULL

typedef struct {
    uint32_t Data1;
    uint16_t Data2;
    uint16_t Data3;
    uint8_t Data4[8];
} EFI_GUID;

#define EFI_GUID(a, b, c, d0, d1, d2, d3, d4, d5, d6, d7) \
    { (a), (b), (c), { (d0), (d1), (d2), (d3), (d4), (d5), (d6), (d7) } }

extern const EFI_GUID aegis_guid_loaded_image;
extern const EFI_GUID aegis_guid_simple_file_system;
extern const EFI_GUID aegis_guid_file_info;
extern const EFI_GUID aegis_guid_global_variable;
extern const EFI_GUID aegis_guid_tcg2;
extern const EFI_GUID aegis_guid_gop;
extern const EFI_GUID aegis_guid_addon_api;

typedef struct {
    uint64_t Signature;
    uint32_t Revision;
    uint32_t HeaderSize;
    uint32_t CRC32;
    uint32_t Reserved;
} EFI_TABLE_HEADER;

typedef struct {
    uint16_t Year;
    uint8_t Month;
    uint8_t Day;
    uint8_t Hour;
    uint8_t Minute;
    uint8_t Second;
    uint8_t Pad1;
    uint32_t Nanosecond;
    int16_t TimeZone;
    uint8_t Daylight;
    uint8_t Pad2;
} EFI_TIME;

/* Prefix of EFI_RUNTIME_SERVICES through GetVariable (EDK2 UefiSpec.h). */
typedef EFI_STATUS (*EFI_GET_TIME)(EFI_TIME *Time, void *Capabilities);
typedef EFI_STATUS (*EFI_GET_VARIABLE)(CHAR16 *VariableName, EFI_GUID *VendorGuid,
                                       uint32_t *Attributes, uint64_t *DataSize,
                                       void *Data);

typedef struct {
    EFI_TABLE_HEADER Hdr;
    EFI_GET_TIME GetTime;
    void *SetTime;
    void *GetWakeupTime;
    void *SetWakeupTime;
    void *SetVirtualAddressMap;
    void *ConvertPointer;
    EFI_GET_VARIABLE GetVariable;
} EFI_RUNTIME_SERVICES_PREFIX;

/* TCG EFI Protocol 2.0 (EDK2 Tcg2Protocol.h). */
typedef struct EFI_TCG2_PROTOCOL EFI_TCG2_PROTOCOL;
typedef EFI_STATUS (*EFI_TCG2_SUBMIT_COMMAND)(EFI_TCG2_PROTOCOL *This,
                                              uint32_t InputParameterBlockSize,
                                              uint8_t *InputParameterBlock,
                                              uint32_t OutputParameterBlockSize,
                                              uint8_t *OutputParameterBlock);

struct EFI_TCG2_PROTOCOL {
    void *GetCapability;
    void *GetEventLog;
    EFI_STATUS (*HashLogExtendEvent)(EFI_TCG2_PROTOCOL *This, uint64_t Flags,
                                     uint64_t DataToHash, uint64_t DataToHashLen,
                                     void *EfiTcgEvent);
    EFI_TCG2_SUBMIT_COMMAND SubmitCommand;
    void *GetActivePcrBanks;
    void *SetActivePcrBanks;
    void *GetResultOfSetActivePcrBanks;
};

typedef struct EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL;

struct EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL {
    EFI_STATUS (*Reset)(EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN ExtendedVerification);
    EFI_STATUS (*OutputString)(EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, const CHAR16 *String);
    void *TestString;
    void *QueryMode;
    void *SetMode;
    void *SetAttribute;
    void *ClearScreen;
    void *SetCursorPosition;
    void *EnableCursor;
    void *Mode;
};

typedef enum {
    EfiReservedMemoryType,
    EfiLoaderCode,
    EfiLoaderData,
    EfiBootServicesCode,
    EfiBootServicesData,
    EfiRuntimeServicesCode,
    EfiRuntimeServicesData,
    EfiConventionalMemory,
    EfiUnusableMemory,
    EfiACPIReclaimMemory,
    EfiACPIMemoryNVS,
    EfiMemoryMappedIO,
    EfiMemoryMappedIOPortSpace,
    EfiPalCode,
    EfiPersistentMemory,
    EfiUnacceptedMemoryType,
    EfiMaxMemoryType
} EFI_MEMORY_TYPE;

typedef struct {
    uint32_t Type;
    EFI_PHYSICAL_ADDRESS PhysicalStart;
    EFI_VIRTUAL_ADDRESS VirtualStart;
    uint64_t NumberOfPages;
    uint64_t Attribute;
} EFI_MEMORY_DESCRIPTOR;

/* EDK2 MdePkg/Include/Protocol/LoadedImage.h layout. */
typedef struct {
    uint32_t Revision;
    EFI_HANDLE ParentHandle;
    void *SystemTable;
    EFI_HANDLE DeviceHandle;
    void *FilePath;
    void *LoadOptions;
    uint32_t LoadOptionsSize;
    void *ImageBase;
    uint64_t ImageSize;
    uint32_t ImageCodeType;
    uint32_t ImageDataType;
    void *Unload;
} EFI_LOADED_IMAGE_PROTOCOL;

/* EFI Graphics Output Protocol (EDK2 GraphicsOutput.h). */
typedef struct {
    uint32_t Version;
    uint32_t HorizontalResolution;
    uint32_t VerticalResolution;
    uint32_t PixelFormat;
    uint32_t RedMask;
    uint32_t GreenMask;
    uint32_t BlueMask;
    uint32_t ReservedMask;
    uint32_t PixelsPerScanLine;
} EFI_GOP_MODE_INFO;

typedef struct {
    uint32_t Mode;
    uint32_t Reserved;
    EFI_GOP_MODE_INFO *Info;
    uint64_t SizeOfInfo;
    EFI_PHYSICAL_ADDRESS FrameBufferBase;
    uint64_t FrameBufferSize;
} EFI_GOP_MODE;

typedef struct EFI_GRAPHICS_OUTPUT_PROTOCOL EFI_GRAPHICS_OUTPUT_PROTOCOL;
struct EFI_GRAPHICS_OUTPUT_PROTOCOL {
    EFI_STATUS (*QueryMode)(EFI_GRAPHICS_OUTPUT_PROTOCOL *This, uint32_t ModeNumber,
                            uint64_t *SizeOfInfo, EFI_GOP_MODE_INFO **Info);
    EFI_STATUS (*SetMode)(EFI_GRAPHICS_OUTPUT_PROTOCOL *This, uint32_t ModeNumber);
    void *Blt;
    EFI_GOP_MODE *Mode;
};

/* Simplified EFI_FILE_PROTOCOL: only the prefix needed for Open/Read/Close. */
typedef struct EFI_FILE_PROTOCOL EFI_FILE_PROTOCOL;
struct EFI_FILE_PROTOCOL {
    uint64_t Revision;
    EFI_STATUS (*Open)(EFI_FILE_PROTOCOL *This, EFI_FILE_PROTOCOL **NewHandle,
                       CHAR16 *FileName, uint64_t OpenMode, uint64_t Attributes);
    EFI_STATUS (*Close)(EFI_FILE_PROTOCOL *This);
    EFI_STATUS (*Delete)(EFI_FILE_PROTOCOL *This);
    EFI_STATUS (*Read)(EFI_FILE_PROTOCOL *This, uint64_t *BufferSize, void *Buffer);
    EFI_STATUS (*Write)(EFI_FILE_PROTOCOL *This, uint64_t *BufferSize, void *Buffer);
    EFI_STATUS (*GetPosition)(EFI_FILE_PROTOCOL *This, uint64_t *Position);
    EFI_STATUS (*SetPosition)(EFI_FILE_PROTOCOL *This, uint64_t Position);
    EFI_STATUS (*GetInfo)(EFI_FILE_PROTOCOL *This, const EFI_GUID *InformationType,
                          uint64_t *BufferSize, void *Buffer);
};

typedef struct {
    uint64_t Revision;
    EFI_STATUS (*OpenVolume)(void *This, EFI_FILE_PROTOCOL **Root);
} EFI_SIMPLE_FILE_SYSTEM_PROTOCOL;

/* Prefix of EFI_BOOT_SERVICES through CreateEventEx, matching EDK2 order. */
typedef EFI_STATUS (*EFI_LOCATE_HANDLE_BUFFER)(uint32_t SearchType,
                                               const EFI_GUID *Protocol,
                                               void *SearchKey,
                                               uint64_t *NoHandles,
                                               EFI_HANDLE **Buffer);

typedef EFI_STATUS (*EFI_INSTALL_PROTOCOL_INTERFACE)(EFI_HANDLE *Handle,
                                                     const EFI_GUID *Protocol,
                                                     uint32_t InterfaceType, void *Interface);
typedef EFI_STATUS (*EFI_UNINSTALL_PROTOCOL_INTERFACE)(EFI_HANDLE Handle,
                                                       const EFI_GUID *Protocol,
                                                       void *Interface);

typedef EFI_STATUS (*EFI_IMAGE_LOAD)(BOOLEAN BootPolicy, EFI_HANDLE ParentImageHandle,
                                     void *DevicePath, void *SourceBuffer,
                                     uint64_t SourceSize, EFI_HANDLE *ImageHandle);
typedef EFI_STATUS (*EFI_IMAGE_START)(EFI_HANDLE ImageHandle, uint64_t *ExitDataSize,
                                      void **ExitData);

typedef struct {
    EFI_TABLE_HEADER Hdr;
    void *RaiseTPL;
    void *RestoreTPL;
    EFI_STATUS (*AllocatePages)(uint32_t Type, EFI_MEMORY_TYPE MemoryType,
                                uint64_t Pages, EFI_PHYSICAL_ADDRESS *Memory);
    EFI_STATUS (*FreePages)(EFI_PHYSICAL_ADDRESS Memory, uint64_t Pages);
    EFI_STATUS (*GetMemoryMap)(uint64_t *MemoryMapSize, EFI_MEMORY_DESCRIPTOR *MemoryMap,
                               uint64_t *MapKey, uint64_t *DescriptorSize,
                               uint32_t *DescriptorVersion);
    EFI_STATUS (*AllocatePool)(EFI_MEMORY_TYPE PoolType, uint64_t Size, void **Buffer);
    EFI_STATUS (*FreePool)(void *Buffer);
    void *CreateEvent;
    void *SetTimer;
    void *WaitForEvent;
    void *SignalEvent;
    void *CloseEvent;
    void *CheckEvent;
    EFI_INSTALL_PROTOCOL_INTERFACE InstallProtocolInterface;
    void *ReinstallProtocolInterface;
    EFI_UNINSTALL_PROTOCOL_INTERFACE UninstallProtocolInterface;
    EFI_STATUS (*HandleProtocol)(EFI_HANDLE Handle, const EFI_GUID *Protocol, void **Interface);
    void *Reserved;
    void *RegisterProtocolNotify;
    void *LocateHandle;
    void *LocateDevicePath;
    void *InstallConfigurationTable;
    EFI_IMAGE_LOAD LoadImage;
    EFI_IMAGE_START StartImage;
    void *Exit;
    void *UnloadImage;
    EFI_STATUS (*ExitBootServices)(EFI_HANDLE ImageHandle, uint64_t MapKey);
    void *GetNextMonotonicCount;
    void *Stall;
    void *SetWatchdogTimer;
    void *ConnectController;
    void *DisconnectController;
    void *OpenProtocol;
    void *CloseProtocol;
    void *OpenProtocolInformation;
    void *ProtocolsPerHandle;
    void *LocateHandleBuffer;
    EFI_STATUS (*LocateProtocol)(const EFI_GUID *Protocol, void *Registration, void **Interface);
    void *InstallMultipleProtocolInterfaces;
    void *UninstallMultipleProtocolInterfaces;
    void *CalculateCrc32;
    void *CopyMem;
    void *SetMem;
    void *CreateEventEx;
} EFI_BOOT_SERVICES;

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
    EFI_RUNTIME_SERVICES_PREFIX *RuntimeServices;
    EFI_BOOT_SERVICES *BootServices;
    uint64_t NumberOfTableEntries;
    void *ConfigurationTable;
} EFI_SYSTEM_TABLE;

/* V entry point (src/main.v). */
uint64_t aegis_main(void *image_handle, EFI_SYSTEM_TABLE *system_table);

/* C entry shim helpers callable from V. */
void aegis_puts_ascii(uint8_t *text, uint64_t length);
uint64_t aegis_boot_alloc_pages(uint64_t pages);
uint64_t aegis_boot_alloc_pool(uint64_t bytes);
uint64_t aegis_boot_get_memmap(uint64_t *size, void *map, uint64_t *map_key,
                              uint64_t *desc_size, uint32_t *desc_version);
uint64_t aegis_boot_exit(uint64_t map_key);
uint64_t aegis_boot_read_file(char *ascii_path, uint64_t *size);
uint64_t aegis_boot_read_optional(char *ascii_path, uint64_t *size);
uint64_t aegis_enum_dir(char *ascii_dir, char *out_names, uint64_t name_cap,
                        uint32_t *out_lens, uint64_t max_names);
uint32_t aegis_bsp_lapic_id(void);
typedef struct {
    uint64_t entry;
    uint64_t cr3;
    uint64_t gdt_desc;
    uint64_t stack_top;
    uint64_t mbi;
} aegis_handoff_args;
void aegis_handoff_x86_64(const aegis_handoff_args *args);
uint64_t aegis_gdt_descriptor(void);
void aegis_enter_kernel_hhdm(uint64_t entry, uint64_t cr3, uint64_t hhdm,
                             uint64_t stack_top);
void aegis_enter_mb2(uint64_t entry, uint64_t cr3, uint64_t stack_top,
                     uint64_t mbi_phys);
void aegis_smp_start_aps(uint64_t cr3, uint64_t ap_stack_base, uint64_t stack_size,
                         const uint64_t *info_goto_ptrs, const uint32_t *apic_ids,
                         uint64_t ap_count, uint64_t hhdm_offset);
/* Versioned narrow API exposed to signed addons via UEFI LocateProtocol.
 * Addons cannot call arbitrary Layer 0 internals or parse untrusted text in
 * the authenticated path; they can only choose among policy-approved slots. */
typedef struct {
    uint64_t revision;
    uint64_t hhdm_offset;
    uint64_t authenticated;
    uint64_t fb_base;
    uint32_t fb_width;
    uint32_t fb_height;
    uint32_t fb_pitch;
    uint16_t fb_bpp;
    uint16_t reserved;
    uint64_t (*select_payload)(uint64_t slot);
    void (*puts_ascii)(const char *text, uint64_t length);
} aegis_addon_api;

uint64_t aegis_addon_run(uint64_t image_addr, uint64_t image_size,
                         uint64_t hhdm_offset, uint64_t authenticated,
                         uint64_t fb_base, uint32_t fb_width,
                         uint32_t fb_height, uint32_t fb_pitch, uint16_t fb_bpp,
                         uint64_t *out_slot);
void aegis_smp_start_aps_a64(uint64_t root, uint64_t ap_stack_base,
                             uint64_t stack_size, const uint64_t *info_goto_ptrs,
                             const uint32_t *mpidrs, uint64_t ap_count,
                             uint64_t hhdm_offset);
void aegis_enter_kernel_a64(uint64_t entry, uint64_t root, uint64_t stack_top);
void aegis_quiesce_interrupts(void);
uint64_t aegis_read64(uint64_t addr);
void aegis_write64(uint64_t addr, uint64_t value);
void aegis_copy(uint64_t dest, uint64_t src, uint64_t len);
void aegis_zero(uint64_t dest, uint64_t len);
void aegis_fail(uint64_t code, uint64_t value);
void aegis_vheap_init(uint64_t base, uint64_t size);
uint64_t aegis_boot_chainload(char *ascii_path);
int aegis_secure_boot_active(void);
uint64_t aegis_tpm_measure(uint32_t pcr, uint64_t data_addr, uint64_t data_len,
                           const char *description);
uint64_t aegis_find_config_table(const EFI_GUID *guid);
int64_t aegis_boot_unix_time(void);
uint64_t aegis_tpm_nv_version(uint64_t *out_version);
int aegis_gop_framebuffer(uint64_t *base, uint64_t *size, uint32_t *width,
                          uint32_t *height, uint32_t *pitch, uint16_t *bpp,
                          uint8_t *masks);

#endif
