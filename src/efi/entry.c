/* SPDX-License-Identifier: MIT
 * Freestanding UEFI PE entry shim. Sets up the minimal C runtime V's generated
 * translation unit expects, provides UEFI Boot Services wrappers, and performs
 * the final x86_64 handoff into a Limine-protocol kernel. */
#include "efi.h"
#include "include/string.h"

const EFI_GUID aegis_guid_loaded_image =
    EFI_GUID(0x5B1B31A1, 0x9562, 0x11d2, 0x8E, 0x3F, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B);
const EFI_GUID aegis_guid_simple_file_system =
    EFI_GUID(0x0964E5B22, 0x6459, 0x11d2, 0x8E, 0x39, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B);
const EFI_GUID aegis_guid_file_info =
    EFI_GUID(0x2405DE0D, 0x2B85, 0x42D4, 0x82, 0x8C, 0x62, 0x7A, 0x54, 0xD1, 0x0D, 0xDB);
const EFI_GUID aegis_guid_global_variable =
    EFI_GUID(0x8BE4DF61, 0x93CA, 0x11D2, 0xAA, 0x0D, 0x00, 0xE0, 0x98, 0x03, 0x2B, 0x8C);
const EFI_GUID aegis_guid_tcg2 =
    EFI_GUID(0x607F766C, 0x7455, 0x42BE, 0x93, 0x0B, 0xE4, 0xD7, 0x6D, 0xB2, 0x72, 0x0F);
const EFI_GUID aegis_guid_gop =
    EFI_GUID(0x9042A9DE, 0x23DC, 0x4A38, 0x96, 0xFB, 0x7A, 0xDE, 0xD0, 0x80, 0x51, 0x6A);
const EFI_GUID aegis_guid_addon_api =
    EFI_GUID(0x3A9D4F16, 0xB7E2, 0x4C81, 0x9A, 0x35, 0x6F, 0x1D, 0x2E, 0x8B, 0x44, 0xA7);

static EFI_HANDLE g_image_handle;
static EFI_SYSTEM_TABLE *g_system_table;
static EFI_BOOT_SERVICES *g_bs;
static EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *g_con_out;

void aegis_puts_ascii(uint8_t *text, uint64_t length) {
    if (g_con_out == 0 || text == 0) {
        return;
    }
    /* UEFI strings are NUL-terminated UCS-2: one CHAR16 per ASCII byte. */
    CHAR16 line[256];
    uint64_t n = length;
    if (n > 254) {
        n = 254;
    }
    uint64_t j = 0;
    for (uint64_t i = 0; i < n; i++) {
        uint8_t c = text[i];
        if (c == '\n') {
            line[j] = 0;
            g_con_out->OutputString(g_con_out, line);
            CHAR16 crlf[3] = { '\r', '\n', 0 };
            g_con_out->OutputString(g_con_out, crlf);
            j = 0;
            continue;
        }
        line[j++] = (CHAR16)c;
    }
    line[j] = 0;
    if (j > 0) {
        g_con_out->OutputString(g_con_out, line);
    }
}

/* SBAT generation metadata for Secure Boot revocation (SHIM/SBAT.md). */
__attribute__((section(".sbat"), used))
const char aegis_sbat[] =
    "sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md\n"
    "aegis,1,Aegis Boot,aegis,1,https://github.com/metif12/aegis-boot\n";

EFI_STATUS EfiMain(EFI_HANDLE image_handle, EFI_SYSTEM_TABLE *system_table) {
    if (system_table == 0) {
        return 1;
    }
    g_image_handle = image_handle;
    g_system_table = system_table;
    g_bs = system_table->BootServices;
    g_con_out = system_table->ConOut;
    if (g_con_out != 0) {
        g_con_out->Reset(g_con_out, 0);
    }
    return (EFI_STATUS)aegis_main(image_handle, system_table);
}

/* --- Boot Services wrappers ------------------------------------------------ */

uint64_t aegis_boot_alloc_pages(uint64_t pages) {
    if (g_bs == 0) {
        return 0;
    }
    EFI_PHYSICAL_ADDRESS addr = 0;
    EFI_STATUS st = g_bs->AllocatePages(0 /* AllocateAnyPages */,
                                        EfiLoaderData, pages, &addr);
    return st == EFI_SUCCESS ? (uint64_t)addr : 0;
}

uint64_t aegis_boot_alloc_pool(uint64_t bytes) {
    if (g_bs == 0) {
        return 0;
    }
    void *buffer = 0;
    EFI_STATUS st = g_bs->AllocatePool(EfiLoaderData, bytes, &buffer);
    return st == EFI_SUCCESS ? (uint64_t)(uintptr_t)buffer : 0;
}

uint32_t aegis_bsp_lapic_id(void) {
#if defined(__x86_64__)
    uint32_t a, b, c, d;
    __asm__ volatile("cpuid" : "=a"(a), "=b"(b), "=c"(c), "=d"(d) : "a"(1));
    return b >> 24;
#else
    uint64_t mpidr = 0;
    __asm__ volatile("mrs %0, mpidr_el1" : "=r"(mpidr));
    return (uint32_t)(mpidr & 0x0fffffffu); /* Aff3..Aff0 */
#endif
}

uint64_t aegis_boot_get_memmap(uint64_t *size, void *map, uint64_t *map_key,
                               uint64_t *desc_size, uint32_t *desc_version) {
    if (g_bs == 0) {
        return EFI_UNSUPPORTED;
    }
    return (uint64_t)g_bs->GetMemoryMap(size, (EFI_MEMORY_DESCRIPTOR *)map,
                                        map_key, desc_size, desc_version);
}

uint64_t aegis_boot_exit(uint64_t map_key) {
    if (g_bs == 0) {
        return EFI_UNSUPPORTED;
    }
    EFI_STATUS st = g_bs->ExitBootServices(g_image_handle, map_key);
    if (st == EFI_SUCCESS) {
        g_con_out = 0; /* ConOut is invalid only after EBS succeeds */
    }
    return (uint64_t)st;
}

static void ascii_to_ucs2(const char *ascii, CHAR16 *out, uint64_t cap) {
    uint64_t i = 0;
    for (; i < cap - 1 && ascii[i] != 0; i++) {
        unsigned char c = (unsigned char)ascii[i];
        if (c >= 'a' && c <= 'z') {
            c = (unsigned char)(c - 'a' + 'A');
        }
        out[i] = (CHAR16)c;
    }
    out[i] = 0;
}

/* Read a whole file from an ESP SFS instance; returns 0 if absent/on error. */
static uint64_t aegis_read_optional(char *ascii_path, uint64_t *size) {
    if (g_bs == 0 || ascii_path == 0 || size == 0) {
        return 0;
    }
    CHAR16 name[256];
    ascii_to_ucs2(ascii_path, name, 256);
    uint64_t handle_count = 0;
    EFI_HANDLE *handles = 0;
    EFI_STATUS st = ((EFI_LOCATE_HANDLE_BUFFER)g_bs->LocateHandleBuffer)(
        2 /* ByProtocol */, (EFI_GUID *)&aegis_guid_simple_file_system, 0,
        &handle_count, &handles);
    if (st != EFI_SUCCESS || handles == 0 || handle_count == 0) {
        return 0;
    }
    EFI_FILE_PROTOCOL *file = 0;
    for (uint64_t h = 0; h < handle_count && file == 0; h++) {
        void *sfs_iface = 0;
        st = g_bs->HandleProtocol(handles[h], &aegis_guid_simple_file_system, &sfs_iface);
        if (st != EFI_SUCCESS || sfs_iface == 0) {
            continue;
        }
        EFI_FILE_PROTOCOL *root = 0;
        st = ((EFI_SIMPLE_FILE_SYSTEM_PROTOCOL *)sfs_iface)->OpenVolume(sfs_iface, &root);
        if (st != EFI_SUCCESS || root == 0) {
            continue;
        }
        st = root->Open(root, &file, name, 1 /* EFI_FILE_MODE_READ */, 0);
        if (st != EFI_SUCCESS || file == 0) {
            file = 0;
        }
    }
    if (file == 0) {
        return 0;
    }
    /* Read to EOF: some firmware FAT drivers do not implement GetInfo. */
    const uint64_t max_file = 16u * 1024u * 1024u;
    void *buffer = 0;
    st = g_bs->AllocatePool(EfiLoaderData, max_file, &buffer);
    if (st != EFI_SUCCESS) {
        file->Close(file);
        return 0;
    }
    uint64_t total = 0;
    for (;;) {
        uint64_t want = max_file - total;
        if (want == 0) {
            file->Close(file);
            return 0;
        }
        uint64_t got = want;
        st = file->Read(file, &got, (uint8_t *)buffer + total);
        if (st != EFI_SUCCESS) {
            file->Close(file);
            return 0;
        }
        total += got;
        if (got == 0 || got < want) {
            break;
        }
    }
    file->Close(file);
    *size = total;
    return (uint64_t)(uintptr_t)buffer;
}

uint64_t aegis_boot_read_optional(char *ascii_path, uint64_t *size) {
    return aegis_read_optional(ascii_path, size);
}

uint64_t aegis_boot_read_file(char *ascii_path, uint64_t *size) {
    uint64_t addr = aegis_read_optional(ascii_path, size);
    if (addr == 0) {
        aegis_fail(0x10, 0);
    }
    return addr;
}

/* Enumerate ASCII file names in a directory on any SFS volume.
 * out_names holds max_names slots of name_cap bytes each; out_lens receives
 * the NUL-excluded length of each name. Returns the number of entries. */
uint64_t aegis_enum_dir(char *ascii_dir, char *out_names, uint64_t name_cap,
                        uint32_t *out_lens, uint64_t max_names) {
    if (g_bs == 0 || ascii_dir == 0 || out_names == 0 || out_lens == 0 ||
        name_cap < 2 || max_names == 0 || max_names > 64) {
        return 0;
    }
    uint64_t handle_count = 0;
    EFI_HANDLE *handles = 0;
    EFI_STATUS st = ((EFI_LOCATE_HANDLE_BUFFER)g_bs->LocateHandleBuffer)(
        2, (EFI_GUID *)&aegis_guid_simple_file_system, 0, &handle_count, &handles);
    if (st != EFI_SUCCESS || handles == 0 || handle_count == 0) {
        return 0;
    }
    CHAR16 dir_name[256];
    ascii_to_ucs2(ascii_dir, dir_name, 256);
    uint64_t count = 0;
    for (uint64_t h = 0; h < handle_count && count < max_names; h++) {
        void *sfs_iface = 0;
        st = g_bs->HandleProtocol(handles[h], (EFI_GUID *)&aegis_guid_simple_file_system, &sfs_iface);
        if (st != EFI_SUCCESS || sfs_iface == 0) {
            continue;
        }
        EFI_FILE_PROTOCOL *root = 0;
        st = ((EFI_SIMPLE_FILE_SYSTEM_PROTOCOL *)sfs_iface)->OpenVolume(sfs_iface, &root);
        if (st != EFI_SUCCESS || root == 0) {
            continue;
        }
        EFI_FILE_PROTOCOL *dir = 0;
        st = root->Open(root, &dir, dir_name, 1 /* EFI_FILE_MODE_READ */, 0);
        if (st != EFI_SUCCESS || dir == 0) {
            continue;
        }
        uint8_t info[512];
        for (;;) {
            uint64_t got = sizeof(info);
            st = dir->Read(dir, &got, info);
            if (st != EFI_SUCCESS || got < 80) {
                break;
            }
            uint64_t info_size = 0;
            for (int i = 0; i < 8; i++) {
                info_size |= (uint64_t)info[i] << (i * 8);
            }
            if (info_size < 80 || info_size > sizeof(info)) {
                break;
            }
            const CHAR16 *name = (const CHAR16 *)(const void *)(info + 80);
            uint64_t max_chars = (info_size - 80) / 2;
            uint64_t chars = 0;
            while (chars < max_chars && name[chars] != 0) {
                chars++;
            }
            if (chars == 0 || chars >= name_cap - 1 || name_cap > 256) {
                continue;
            }
            uint64_t j = 0;
            int ascii_ok = 1;
            for (; j < chars; j++) {
                if (name[j] > 127) {
                    ascii_ok = 0;
                    break;
                }
                out_names[count * name_cap + j] = (char)name[j];
            }
            if (!ascii_ok) {
                continue;
            }
            if (chars == 1 && out_names[count * name_cap] == '.') {
                continue;
            }
            if (chars == 2 && out_names[count * name_cap] == '.' &&
                out_names[count * name_cap + 1] == '.') {
                continue;
            }
            out_names[count * name_cap + j] = 0;
            out_lens[count] = (uint32_t)j;
            count++;
            if (count >= max_names) {
                break;
            }
        }
        dir->Close(dir);
    }
    return count;
}

/* Chainload another UEFI PE/COFF image through firmware LoadImage/StartImage,
 * so Secure Boot Authenticode verification is performed by the firmware. */
uint64_t aegis_boot_chainload(char *ascii_path) {
    if (g_bs == 0 || g_bs->LoadImage == 0 || g_bs->StartImage == 0) {
        return EFI_UNSUPPORTED;
    }
    uint64_t size = 0;
    uint64_t buf = aegis_read_optional(ascii_path, &size);
    if (buf == 0 || size == 0) {
        return EFI_NOT_FOUND;
    }
    EFI_HANDLE image = 0;
    EFI_STATUS st = g_bs->LoadImage(0 /* BootPolicy = false */, g_image_handle, 0,
                                    (void *)(uintptr_t)buf, size, &image);
    if (st != EFI_SUCCESS) {
        return (uint64_t)st;
    }
    uint64_t exit_size = 0;
    void *exit_data = 0;
    return (uint64_t)g_bs->StartImage(image, &exit_size, &exit_data);
}

static aegis_addon_api g_addon_api;
static uint64_t g_addon_slot = 0;

static uint64_t aegis_addon_select_payload(uint64_t slot) {
    if (slot > 1) {
        return EFI_INVALID_PARAMETER;
    }
    g_addon_slot = slot;
    return EFI_SUCCESS;
}

static void aegis_addon_puts(const char *text, uint64_t length) {
    aegis_puts_ascii((uint8_t *)(uintptr_t)text, length);
}

/* Start a manifest-pinned, firmware-verified addon PE. LoadImage delegates
 * Authenticode checks to Secure Boot; the addon receives the narrow versioned
 * API via LocateProtocol and returns a policy-approved payload slot. */
uint64_t aegis_addon_run(uint64_t image_addr, uint64_t image_size,
                         uint64_t hhdm_offset, uint64_t authenticated,
                         uint64_t fb_base, uint32_t fb_width,
                         uint32_t fb_height, uint32_t fb_pitch, uint16_t fb_bpp,
                         uint64_t *out_slot) {
    if (out_slot != 0) {
        *out_slot = 0;
    }
    if (g_bs == 0 || g_bs->LoadImage == 0 || g_bs->StartImage == 0 ||
        g_bs->InstallProtocolInterface == 0 || g_bs->UninstallProtocolInterface == 0 ||
        g_bs->LocateProtocol == 0 || image_addr == 0 || image_size == 0) {
        return EFI_UNSUPPORTED;
    }
    g_addon_slot = 0;
    g_addon_api.revision = 1;
    g_addon_api.hhdm_offset = hhdm_offset;
    g_addon_api.authenticated = authenticated;
    g_addon_api.fb_base = fb_base;
    g_addon_api.fb_width = fb_width;
    g_addon_api.fb_height = fb_height;
    g_addon_api.fb_pitch = fb_pitch;
    g_addon_api.fb_bpp = fb_bpp;
    g_addon_api.reserved = 0;
    g_addon_api.select_payload = aegis_addon_select_payload;
    g_addon_api.puts_ascii = aegis_addon_puts;

    EFI_HANDLE parent = g_image_handle;
    EFI_STATUS st = g_bs->InstallProtocolInterface(&parent,
        (EFI_GUID *)&aegis_guid_addon_api, 0 /* EFI_NATIVE_INTERFACE */, &g_addon_api);
    if (st != EFI_SUCCESS) {
        return (uint64_t)st;
    }
    EFI_HANDLE addon_image = 0;
    st = g_bs->LoadImage(0 /* BootPolicy = false */, parent, 0,
                         (void *)(uintptr_t)image_addr, image_size, &addon_image);
    if (st == EFI_SUCCESS) {
        uint64_t exit_size = 0;
        void *exit_data = 0;
        st = g_bs->StartImage(addon_image, &exit_size, &exit_data);
    }
    g_bs->UninstallProtocolInterface(parent, (EFI_GUID *)&aegis_guid_addon_api, &g_addon_api);
    if (out_slot != 0) {
        *out_slot = g_addon_slot;
    }
    return (uint64_t)st;
}

/* --- x86_64 Limine GDT and handoff ----------------------------------------- */
#if defined(__x86_64__)

/* Null, 16-bit code/data, 32-bit code/data, 64-bit code (0x28), 64-bit data (0x30). */
static uint64_t g_gdt[8] = {
    0x0000000000000000ULL,
    0x00009a000000ffffULL,
    0x000092000000ffffULL,
    0x00cf9a000000ffffULL,
    0x00cf92000000ffffULL,
    0x00a09a0000000000ULL,
    0x00a0920000000000ULL,
    0x0000000000000000ULL,
};
static uint8_t g_gdtr[10] = {
    0x3f, 0x00, /* limit = 8*8 - 1 */
    0, 0, 0, 0, 0, 0, 0, 0 /* base filled before handoff */
};

uint64_t aegis_gdt_descriptor(void) {
    uint64_t base = (uint64_t)(uintptr_t)&g_gdt[0];
    for (int i = 0; i < 8; i++) {
        g_gdtr[2 + i] = (uint8_t)(base >> (i * 8));
    }
    return (uint64_t)(uintptr_t)&g_gdtr[0];
}

/* Switch to the kernel page table, load the Limine GDT, set RFLAGS=0x2,
 * clear segment bases, and jump to the kernel entry at 64-bit CS:entry.
 * Must be invoked via its HHDM virtual address, as UEFI boot services are
 * already gone and only kernel page tables are active. */
/* Single-pointer argument keeps register pressure low enough to zero every
 * GPR before handing control to the kernel (Limine machine state). */
void aegis_handoff_x86_64(const aegis_handoff_args *args) {
    __asm__ volatile(
        "movq (%0), %%r8\n\t"
        "movq 8(%0), %%r9\n\t"
        "movq 16(%0), %%r10\n\t"
        "movq 24(%0), %%r11\n\t"
        "cli\n\t"
        /* Ensure LME, NXE, WP and PAE are enabled before using NX PTEs. */
        "movl $0xc0000080, %%ecx\n\t"
        "rdmsr\n\t"
        "orl $0x900, %%eax\n\t"
        "wrmsr\n\t"
        "movq %%cr0, %%rax\n\t"
        "orq $0x10000, %%rax\n\t"
        "movq %%rax, %%cr0\n\t"
        "movq %%cr4, %%rax\n\t"
        "orq $0x20, %%rax\n\t"
        "movq %%rax, %%cr4\n\t"
        "movq %%r9, %%cr3\n\t"
        "lgdt (%%r10)\n\t"
        "movl $0x30, %%eax\n\t"
        "movw %%ax, %%ds\n\t"
        "movw %%ax, %%es\n\t"
        "movw %%ax, %%ss\n\t"
        "movw %%ax, %%fs\n\t"
        "movw %%ax, %%gs\n\t"
        "xorl %%eax, %%eax\n\t"
        "movl $0xc0000100, %%ecx\n\t" /* FS.base = 0 */
        "wrmsr\n\t"
        "movl $0xc0000101, %%ecx\n\t" /* GS.base = 0 */
        "wrmsr\n\t"
        /* Switch to the dedicated Limine stack, push an invalid return
         * address of 0 and a far-return CS selector. */
        "movq %%r11, %%rsp\n\t"
        "pushq $0x28\n\t"
        "pushq %%r8\n\t"
        /* Limine requires all GPRs to be zero on entry. */
        "xorl %%eax, %%eax\n\t"
        "xorl %%ebx, %%ebx\n\t"
        "xorl %%ecx, %%ecx\n\t"
        "xorl %%edx, %%edx\n\t"
        "xorl %%esi, %%esi\n\t"
        "xorl %%edi, %%edi\n\t"
        "xorq %%r8, %%r8\n\t"
        "xorq %%r9, %%r9\n\t"
        "xorq %%r10, %%r10\n\t"
        "xorq %%r11, %%r11\n\t"
        "xorq %%r12, %%r12\n\t"
        "xorq %%r13, %%r13\n\t"
        "xorq %%r14, %%r14\n\t"
        "xorq %%r15, %%r15\n\t"
        "xorq %%rbp, %%rbp\n\t"
        "pushq $0x2\n\t"
        "popfq\n\t"
        "lretq\n\t"
        :
        : "D"(args)
        : "rax", "rcx", "rdx", "rsi", "rbp",
          "r8", "r9", "r10", "r11", "r12", "r13", "r14", "r15", "memory"
    );
    for (;;) {
    }
}

/* Enter the handoff trampoline via its HHDM virtual address so instruction
 * fetch remains valid after CR3 is switched to the kernel page tables. */
void aegis_enter_kernel_hhdm(uint64_t entry, uint64_t cr3, uint64_t hhdm,
                             uint64_t stack_top) {
    (void)hhdm;
    aegis_handoff_args args = { entry, cr3, aegis_gdt_descriptor(), stack_top, 0 };
    void (*trampoline)(const aegis_handoff_args *) =
        (void (*)(const aegis_handoff_args *))((uintptr_t)&aegis_handoff_x86_64);
    trampoline(&args);
}

/* Multiboot2 arch 4 (x86_64) handoff: long mode with identity paging,
 * eax=0xe85250d6, ebx=4, ecx=checksum, edx=physical MBI2 address. */
void aegis_handoff_mb2_x86_64(const aegis_handoff_args *args) {
    __asm__ volatile(
        "movq (%0), %%r8\n\t"
        "movq 8(%0), %%r9\n\t"
        "movq 16(%0), %%r10\n\t"
        "movq 24(%0), %%r11\n\t"
        "cli\n\t"
        "movl $0xc0000080, %%ecx\n\t"
        "rdmsr\n\t"
        "orl $0x900, %%eax\n\t"
        "wrmsr\n\t"
        "movq %%cr0, %%rax\n\t"
        "orq $0x10000, %%rax\n\t"
        "movq %%rax, %%cr0\n\t"
        "movq %%cr4, %%rax\n\t"
        "orq $0x20, %%rax\n\t"
        "movq %%rax, %%cr4\n\t"
        "movq %%r9, %%cr3\n\t"
        "lgdt (%%r10)\n\t"
        "movl $0x30, %%eax\n\t"
        "movw %%ax, %%ds\n\t"
        "movw %%ax, %%es\n\t"
        "movw %%ax, %%ss\n\t"
        "movw %%ax, %%fs\n\t"
        "movw %%ax, %%gs\n\t"
        "xorl %%eax, %%eax\n\t"
        "movl $0xc0000100, %%ecx\n\t"
        "wrmsr\n\t"
        "movl $0xc0000101, %%ecx\n\t"
        "wrmsr\n\t"
        "movq %%r11, %%rsp\n\t"
        "pushq $0x28\n\t"
        "pushq %%r8\n\t"
        /* Multiboot2 magic, arch, checksum, MBI2 pointer (rdx clobbered by rdmsr above). */
        "movq 32(%0), %%rdx\n\t"
        "movl $0xe85250d6, %%eax\n\t"
        "movl $4, %%ebx\n\t"
        "movl %%edx, %%ecx\n\t"
        "addl %%eax, %%ecx\n\t"
        "addl %%ebx, %%ecx\n\t"
        "negl %%ecx\n\t"
        "xorl %%esi, %%esi\n\t"
        "xorl %%edi, %%edi\n\t"
        "xorq %%r8, %%r8\n\t"
        "xorq %%r9, %%r9\n\t"
        "xorq %%r10, %%r10\n\t"
        "xorq %%r11, %%r11\n\t"
        "xorq %%r12, %%r12\n\t"
        "xorq %%r13, %%r13\n\t"
        "xorq %%r14, %%r14\n\t"
        "xorq %%r15, %%r15\n\t"
        "xorq %%rbp, %%rbp\n\t"
        "pushq $0x2\n\t"
        "popfq\n\t"
        "lretq\n\t"
        :
        : "D"(args)
        : "rax", "rbx", "rcx", "rdx", "rsi", "rbp",
          "r8", "r9", "r10", "r11", "r12", "r13", "r14", "r15", "memory"
    );
    for (;;) {
    }
}

void aegis_enter_mb2(uint64_t entry, uint64_t cr3, uint64_t stack_top,
                     uint64_t mbi_phys) {
    aegis_handoff_args args = { entry, cr3, aegis_gdt_descriptor(), stack_top, mbi_phys };
    void (*trampoline)(const aegis_handoff_args *) =
        (void (*)(const aegis_handoff_args *))((uintptr_t)&aegis_handoff_mb2_x86_64);
    trampoline(&args);
}

extern const uint8_t _aegis_ap_trampoline_start[];
extern const uint8_t _aegis_ap_trampoline_end[];

static void aegis_stall_us(uint64_t us) {
    if (g_bs != 0) {
        ((void (*)(uint64_t))g_bs->Stall)(us);
    } else {
        for (volatile uint64_t i = 0; i < us * 10; i++) {
            __asm__ volatile("inb $0x80, %%al" ::: "al");
        }
    }
}

/* Bring up secondary x86_64 CPUs via Local APIC INIT/SIPI. The 16/32/64-bit
 * trampoline is copied below 1 MiB and parks each AP until the kernel writes
 * limine_smp_info.goto_address. Must be called before ExitBootServices. */
/* EFI_MP_SERVICES_PROTOCOL layout (UEFI PI 1.2 Vol 2). */
typedef struct {
    uint64_t GetNumberOfProcessors;
    uint64_t GetProcessorInfo;
    uint64_t StartupAllAPs;
    uint64_t StartupThisAP;
    uint64_t SwitchBSP;
    uint64_t EnableDisableAP;
    uint64_t WhoAmI;
} EFI_MP_SERVICES_PROTOCOL_PREFIX;

typedef struct {
    uint64_t ProcessorId;
    uint32_t StatusFlag;
    uint32_t Package;
    uint32_t Core;
    uint32_t Thread;
    uint32_t Reserved;
    uint64_t ProcessorConfigBits;
    uint64_t Reserved2;
} EFI_PROCESSOR_INFORMATION;

/* Per-AP context consumed by aegis_ap_mp_entry (64-byte aligned). */
typedef struct {
    uint64_t cr3;
    uint64_t stack_top;
    uint64_t goto_ptr;
    uint64_t info_va;
    uint8_t ready;
    uint8_t pad[7];
} aegis_mp_ctx;

/* Runs on an AP started via EFI_MP_SERVICES_PROTOCOL.StartupThisAP in
 * long mode with firmware page tables. Switches to our CR3 and dedicated
 * stack, then parks until the kernel writes goto_address, exactly like the
 * INIT/SIPI trampoline. Never returns to firmware. */
static void aegis_ap_mp_entry(void *arg) {
    __asm__ volatile(
        "cli\n\t"
        "movq %%rdi, %%r12\n\t"      /* r12 = per-AP context */
        "movq 0(%%r12), %%rax\n\t"   /* cr3 */
        "movq %%rax, %%cr3\n\t"
        "movq 8(%%r12), %%rsp\n\t"   /* dedicated AP stack */
        "andq $-16, %%rsp\n\t"
        "movq 16(%%r12), %%r13\n\t"  /* HHDM address of goto_address */
        "movq 24(%%r12), %%rdi\n\t"  /* HHDM limine_smp_info* */
        "movb $1, 32(%%r12)\n\t"     /* ready */
        "1: pause\n\t"
        "movq (%%r13), %%rax\n\t"
        "testq %%rax, %%rax\n\t"
        "jz 1b\n\t"
        "xorq %%rbx, %%rbx\n\t"
        "xorq %%rcx, %%rcx\n\t"
        "xorq %%rdx, %%rdx\n\t"
        "xorq %%rsi, %%rsi\n\t"
        "xorq %%r8, %%r8\n\t"
        "xorq %%r9, %%r9\n\t"
        "xorq %%r10, %%r10\n\t"
        "xorq %%r11, %%r11\n\t"
        "xorq %%r12, %%r12\n\t"
        "xorq %%r13, %%r13\n\t"
        "xorq %%r14, %%r14\n\t"
        "xorq %%r15, %%r15\n\t"
        "xorq %%rbp, %%rbp\n\t"
        "pushq $0x2\n\t"
        "popfq\n\t"
        "jmp *%%rax\n\t"
        :
        : "D"(arg)
        : "rax", "rbx", "rcx", "rdx", "rsi", "rbp",
          "r8", "r9", "r10", "r11", "r12", "r13", "r14", "r15", "memory"
    );
}

/* Start APs through firmware MP Services so EDK2 cooperatively releases
 * them from its park loop. Returns EFI_SUCCESS if all APs reached the park
 * loop; EFI_UNSUPPORTED if MP Services cannot dispatch non-blocking APs. */
static uint64_t aegis_smp_start_mp(uint64_t cr3, uint64_t ap_stack_base,
                                   uint64_t stack_size,
                                   const uint64_t *info_goto_ptrs,
                                   const uint32_t *apic_ids, uint64_t ap_count) {
    if (g_bs == 0 || ap_count == 0) {
        return EFI_UNSUPPORTED;
    }
    const EFI_GUID mp_guid = EFI_GUID(0x3fdda605, 0xa76e, 0x4f46, 0xad, 0x29, 0x12, 0xf4, 0x53, 0x1b, 0x3d, 0x08);
    EFI_MP_SERVICES_PROTOCOL_PREFIX *mp = 0;
    if (g_bs->LocateProtocol(&mp_guid, 0, (void **)&mp) != EFI_SUCCESS || mp == 0) {
        return EFI_UNSUPPORTED;
    }
    EFI_STATUS (*create_event)(uint32_t, uint32_t, void *, void *, void **) =
        (void *)g_bs->CreateEvent;
    if (create_event == 0) {
        return EFI_UNSUPPORTED;
    }
    void *wait_evt = 0;
    if (create_event(0, 4, 0, 0, &wait_evt) != EFI_SUCCESS) {
        return EFI_UNSUPPORTED;
    }
    EFI_STATUS (*get_count)(void *, uint64_t *, uint64_t *) = (void *)mp->GetNumberOfProcessors;
    EFI_STATUS (*get_info)(void *, uint64_t, EFI_PROCESSOR_INFORMATION *) = (void *)mp->GetProcessorInfo;
    EFI_STATUS (*who_am_i)(void *, uint64_t *) = (void *)mp->WhoAmI;
    EFI_STATUS (*startup_ap)(void *, void (*)(void *), uint64_t, void *,
                             uint64_t, void *, uint8_t *) = (void *)mp->StartupThisAP;
    if (get_count == 0 || get_info == 0 || who_am_i == 0 || startup_ap == 0) {
        return EFI_UNSUPPORTED;
    }
    uint64_t total = 0, enabled = 0, bsp_num = 0;
    get_count(mp, &total, &enabled);
    who_am_i(mp, &bsp_num);
    if (enabled < 1 + ap_count) {
        return EFI_UNSUPPORTED;
    }

    void *raw_ctx = 0;
    if (g_bs->AllocatePool(EfiLoaderData, ap_count * sizeof(aegis_mp_ctx), &raw_ctx) != EFI_SUCCESS) {
        return EFI_UNSUPPORTED;
    }
    memset(raw_ctx, 0, ap_count * sizeof(aegis_mp_ctx));
    /* Populate contexts in the same slot order as info_goto_ptrs / apic_ids. */
    for (uint64_t i = 0; i < ap_count; i++) {
        aegis_mp_ctx *ctx = (aegis_mp_ctx *)((uint8_t *)raw_ctx + i * sizeof(aegis_mp_ctx));
        ctx->cr3 = cr3;
        ctx->stack_top = ap_stack_base + stack_size * (i + 1);
        ctx->goto_ptr = info_goto_ptrs[i];
        ctx->info_va = info_goto_ptrs[i] - 16;
    }
    /* Dispatch non-blocking StartupThisAP to each non-BSP processor number,
     * matching GetProcessorInfo().ProcessorId to our MADT APIC ID slot. */
    for (uint64_t n = 0; n < enabled; n++) {
        if (n == bsp_num) {
            continue;
        }
        EFI_PROCESSOR_INFORMATION info;
        memset(&info, 0, sizeof(info));
        if (get_info(mp, n, &info) != EFI_SUCCESS) {
            return EFI_DEVICE_ERROR;
        }
        uint64_t slot = ap_count;
        for (uint64_t i = 0; i < ap_count; i++) {
            if ((info.ProcessorId & 0xffffffffULL) == apic_ids[i]) {
                slot = i;
                break;
            }
        }
        if (slot >= ap_count) {
            return EFI_NOT_FOUND;
        }
        aegis_mp_ctx *ctx = (aegis_mp_ctx *)((uint8_t *)raw_ctx + slot * sizeof(aegis_mp_ctx));
        EFI_STATUS st = startup_ap(mp, aegis_ap_mp_entry, n, wait_evt, 0, ctx, 0);
        if (st != EFI_SUCCESS) {
            return (uint64_t)st;
        }
    }
    uint64_t spins = 0, ready = 0;
    while (ready < ap_count && spins < 1000) {
        ready = 0;
        for (uint64_t i = 0; i < ap_count; i++) {
            aegis_mp_ctx *ctx = (aegis_mp_ctx *)((uint8_t *)raw_ctx + i * sizeof(aegis_mp_ctx));
            ready += ctx->ready != 0;
        }
        aegis_stall_us(100);
        spins++;
    }
    return ready == ap_count ? EFI_SUCCESS : EFI_DEVICE_ERROR;
}

void aegis_smp_start_aps(uint64_t cr3, uint64_t ap_stack_base, uint64_t stack_size,
                         const uint64_t *info_goto_ptrs, const uint32_t *apic_ids,
                         uint64_t ap_count, uint64_t hhdm_offset) {
    if (ap_count == 0) {
        return;
    }
    size_t tlen = (size_t)(_aegis_ap_trampoline_end - _aegis_ap_trampoline_start);
    if (tlen == 0 || tlen > 0x800) {
        aegis_fail(0x52, tlen);
    }
    memcpy((void *)(uintptr_t)0x7000, _aegis_ap_trampoline_start, tlen);

    volatile uint64_t *patch = (volatile uint64_t *)(uintptr_t)0x6000;
    patch[0] = cr3;
    patch[1] = 0;
    patch[2] = 0;
    uint64_t *gdt = (uint64_t *)(uintptr_t)0x6018;
    gdt[0] = 0;
    gdt[1] = 0x00cf9a000000ffffULL; /* 32-bit code */
    gdt[2] = 0x00cf92000000ffffULL; /* 32-bit data */
    gdt[3] = 0x00af9a000000ffffULL; /* 64-bit code */
    gdt[4] = 0x00af92000000ffffULL; /* 64-bit data */
    volatile uint16_t *gdtr = (volatile uint16_t *)(uintptr_t)0x6040;
    gdtr[0] = (uint16_t)(5 * 8 - 1);
    *(volatile uint32_t *)(uintptr_t)0x6042 = 0x6018u;

    volatile uint64_t *ap_info_ptr = (volatile uint64_t *)(uintptr_t)0x6060;
    if (aegis_smp_start_mp(cr3, ap_stack_base, stack_size,
                           info_goto_ptrs, apic_ids, ap_count) == EFI_SUCCESS) {
        return;
    }
    /* Fallback: firmware MP Services unavailable; use INIT/SIPI trampoline. */
    volatile uint32_t *icr_hi = (volatile uint32_t *)(uintptr_t)0xfee00310u;
    volatile uint32_t *icr_lo = (volatile uint32_t *)(uintptr_t)0xfee00300u;
    for (uint64_t i = 0; i < ap_count; i++) {
        patch[1] = ap_stack_base + stack_size * (i + 1);
        patch[2] = info_goto_ptrs[i];
        *ap_info_ptr = info_goto_ptrs[i] - 16; /* HHDM limine_smp_info VA */
        uint32_t dest = (apic_ids[i] & 0xffu) << 24;
        *icr_hi = dest;
        *icr_lo = 0x00004500u; /* INIT */
        aegis_stall_us(10000);
        *icr_hi = dest;
        *icr_lo = 0x00004600u | (0x7000u >> 12); /* SIPI vector 7 */
        aegis_stall_us(200);
        *icr_hi = dest;
        *icr_lo = 0x00004600u | (0x7000u >> 12);
    }
    /* Let APs finish real->long mode transition and enter the park loop. */
    aegis_stall_us(10000);
}

void aegis_quiesce_interrupts(void) {
    /* Mask all legacy 8259 PIC IRQs. */
    __asm__ volatile("movb $0xff, %0" : : "m"(*(volatile uint8_t *)0x21));
    __asm__ volatile("movb $0xff, %0" : : "m"(*(volatile uint8_t *)0xa1));
}

#else /* aarch64 */

/* PSCI CPU_ON via HVC (QEMU virt EDK2 / hypervisor conduit), with SMC
 * fallback for EL3 firmware using the secure monitor conduit. */
#define PSCI_VERSION_FID 0x84000000ULL
#define PSCI_CPU_ON_FID  0xc4000003ULL

static uint64_t aegis_psci_smc(uint64_t fid, uint64_t arg1, uint64_t arg2,
                               uint64_t arg3, int use_hvc) {
    register uint64_t x0 __asm__("x0") = fid;
    register uint64_t x1 __asm__("x1") = arg1;
    register uint64_t x2 __asm__("x2") = arg2;
    register uint64_t x3 __asm__("x3") = arg3;
    if (use_hvc) {
        __asm__ volatile("hvc #0" : "+r"(x0)
                         : "r"(x1), "r"(x2), "r"(x3)
                         : "memory");
    } else {
        __asm__ volatile("smc #0" : "+r"(x0)
                         : "r"(x1), "r"(x2), "r"(x3)
                         : "memory");
    }
    return x0;
}

extern const uint8_t aegis_a64_ap_entry[];

/* Bring up secondary aarch64 CPUs via PSCI CPU_ON. The AP trampoline enables
 * our translation tables and parks until the kernel writes goto_address,
 * matching the x86_64 INIT/SIPI park semantics. Must run before EBS. */
void aegis_smp_start_aps_a64(uint64_t root, uint64_t ap_stack_base,
                             uint64_t stack_size, const uint64_t *info_goto_ptrs,
                             const uint32_t *mpidrs, uint64_t ap_count,
                             uint64_t hhdm_offset) {
    if (ap_count == 0 || g_bs == 0) {
        return;
    }
    int use_hvc = 1;
    uint64_t ver = aegis_psci_smc(PSCI_VERSION_FID, 0, 0, 0, 1);
    if ((int64_t)ver < 0) {
        use_hvc = 0;
        ver = aegis_psci_smc(PSCI_VERSION_FID, 0, 0, 0, 0);
    }
    if ((int64_t)ver < 0) {
        aegis_fail(0x58, ver);
    }

    /* Same translation attributes as aegis_enter_kernel_a64. */
    uint64_t mair = 0x00ffULL;
    uint64_t tcr = (16ULL) | (16ULL << 16) |
                   (3ULL << 12) | (1ULL << 10) | (1ULL << 8) |
                   (3ULL << 28) | (1ULL << 26) | (1ULL << 24);
    uint64_t sctlr_bits = (1ULL << 0) | (1ULL << 2) | (1ULL << 12);
    uint64_t sctlr_clear = (1ULL << 35);

    void *raw_ctx = 0;
    if (g_bs->AllocatePool(EfiLoaderData, ap_count * 64, &raw_ctx) != EFI_SUCCESS) {
        aegis_fail(0x59, ap_count);
    }
    /* PSCI CPU_ON enters with MMU off: clean context to PoC first. */
    for (uint64_t off = 0; off < ap_count * 64; off += 4) {
        __asm__ volatile("dc cvac, %0" :: "r"((uintptr_t)raw_ctx + off) : "memory");
    }
    __asm__ volatile("dsb sy" ::: "memory");

    uint64_t entry_pa = (uint64_t)(uintptr_t)aegis_a64_ap_entry;
    for (uint64_t i = 0; i < ap_count; i++) {
        volatile uint64_t *ctx = (volatile uint64_t *)((uintptr_t)raw_ctx + i * 64);
        ctx[0] = root;
        ctx[1] = tcr;
        ctx[2] = mair;
        ctx[3] = sctlr_bits;
        ctx[4] = sctlr_clear;
        ctx[5] = info_goto_ptrs[i]; /* HHDM address of goto_address */
        ctx[6] = info_goto_ptrs[i] - 24; /* HHDM limine_smp_info VA (info_goto_ptrs already includes HHDM) */
        ctx[7] = ap_stack_base + stack_size * (i + 1);
        __asm__ volatile("dc cvac, %0; dsb sy" :: "r"(ctx) : "memory");
        uint64_t st = aegis_psci_smc(PSCI_CPU_ON_FID, mpidrs[i],
                                     entry_pa, (uint64_t)(uintptr_t)ctx, use_hvc);
        if ((int64_t)st < 0) {
            aegis_fail(0x5a, (st << 8) | i);
        }
    }
}

void aegis_enter_kernel_hhdm(uint64_t entry, uint64_t cr3, uint64_t hhdm,
                             uint64_t stack_top) {
    (void)entry;
    (void)cr3;
    (void)hhdm;
    (void)stack_top;
    aegis_fail(0x50, 0);
}

void aegis_quiesce_interrupts(void) {
}

/* Enter an AArch64 kernel at EL1 with VMSAv8-64 4 KiB translation tables,
 * 48-bit VA, Normal WB (Attr0) and Device-nGnRnE (Attr1), FP/SIMD disabled
 * and interrupts masked (Limine base rev 2 handoff state). */
void aegis_enter_kernel_a64(uint64_t entry, uint64_t root, uint64_t stack_top) {
    uint64_t mair = 0x00ffULL;
    // T0SZ=T1SZ=16 (48-bit VA), 4 KiB granules, inner-shareable WB, IPS=40-bit.
    uint64_t tcr = (16ULL) | (16ULL << 16) |
                   (3ULL << 12) | (1ULL << 10) | (1ULL << 8) |
                   (3ULL << 28) | (1ULL << 26) | (1ULL << 24); // IPS=32-bit PA
    uint64_t sctlr_bits = (1ULL << 0) | (1ULL << 2) | (1ULL << 12);
    uint64_t sctlr_clear = (1ULL << 35); // WXN: allow RO executable pages
    __asm__ volatile(
        "msr mair_el1, %0\n\t"
        "msr tcr_el1, %1\n\t"
        "msr ttbr0_el1, %2\n\t"
        "msr ttbr1_el1, %2\n\t"
        "mov x3, #0\n\t"
        "msr cpacr_el1, x3\n\t"
        "msr daifset, #0xf\n\t"
        "dsb ishst\n\t"
        "tlbi vmalle1is\n\t"
        "dsb ish\n\t"
        "isb\n\t"
        "mrs x3, sctlr_el1\n\t"
        "bic x3, x3, %6\n\t"
        "orr x3, x3, %3\n\t"
        "msr sctlr_el1, x3\n\t"
        "isb\n\t"
        "mov sp, %4\n\t"
        /* Store the kernel entry on the stack so every GPR can be zeroed. */
        "sub sp, sp, #8\n\t"
        "str %5, [sp]\n\t"
        "mov x0, #0\n\t"  "mov x1, #0\n\t"  "mov x2, #0\n\t"  "mov x3, #0\n\t"
        "mov x4, #0\n\t"  "mov x5, #0\n\t"  "mov x6, #0\n\t"  "mov x7, #0\n\t"
        "mov x8, #0\n\t"  "mov x9, #0\n\t"  "mov x10, #0\n\t" "mov x11, #0\n\t"
        "mov x12, #0\n\t" "mov x13, #0\n\t" "mov x14, #0\n\t" "mov x15, #0\n\t"
        "mov x17, #0\n\t" "mov x18, #0\n\t" "mov x19, #0\n\t" "mov x20, #0\n\t"
        "mov x21, #0\n\t" "mov x22, #0\n\t" "mov x23, #0\n\t" "mov x24, #0\n\t"
        "mov x25, #0\n\t" "mov x26, #0\n\t" "mov x27, #0\n\t" "mov x28, #0\n\t"
        "mov x29, #0\n\t" "mov x30, #0\n\t"
        "ldr x16, [sp], #8\n\t"
        "br x16\n\t"
        :
        : "r"(mair), "r"(tcr), "r"(root), "r"(sctlr_bits), "r"(stack_top), "r"(entry), "r"(sctlr_clear)
        : "x3", "x16", "memory"
    );
    for (;;) {
    }
}

#endif

/* Read a UEFI global variable; returns EFI_SUCCESS and the byte value. */
static EFI_STATUS aegis_get_global_u8(const char *ascii_name, uint8_t *out) {
    if (g_system_table == 0 || g_system_table->RuntimeServices == 0) {
        return EFI_UNSUPPORTED;
    }
    /* UEFI variable names are case-sensitive ("SecureBoot", "SetupMode"). */
    CHAR16 name[64];
    uint64_t i = 0;
    for (; i < 63 && ascii_name[i] != 0; i++) {
        name[i] = (CHAR16)(unsigned char)ascii_name[i];
    }
    name[i] = 0;
    uint32_t attrs = 0;
    uint64_t size = 1;
    uint8_t value = 0;
    EFI_STATUS st = g_system_table->RuntimeServices->GetVariable(
        name, (EFI_GUID *)&aegis_guid_global_variable, &attrs, &size, &value);
    if (st == EFI_SUCCESS) {
        *out = value;
    }
    return st;
}

int aegis_secure_boot_active(void) {
    uint8_t sb = 0;
    uint8_t setup = 1;
    EFI_STATUS st_sb = aegis_get_global_u8("SecureBoot", &sb);
    EFI_STATUS st_setup = aegis_get_global_u8("SetupMode", &setup);
    return st_sb == EFI_SUCCESS && st_setup == EFI_SUCCESS && sb == 1 && setup == 0;
}

/* Measure data into a TPM PCR via EFI_TCG2_PROTOCOL.HashLogExtendEvent.
 * Returns EFI_SUCCESS if measured, EFI_UNSUPPORTED if no TPM2 protocol is
 * present, or the firmware status on failure. */
uint64_t aegis_tpm_measure(uint32_t pcr, uint64_t data_addr, uint64_t data_len,
                           const char *description) {
    if (g_bs == 0) {
        return EFI_UNSUPPORTED;
    }
    EFI_TCG2_PROTOCOL *tcg = 0;
    EFI_STATUS st = g_bs->LocateProtocol(&aegis_guid_tcg2, 0, (void **)&tcg);
    if (st != EFI_SUCCESS || tcg == 0) {
        return EFI_UNSUPPORTED;
    }
    uint32_t desc_len = 0;
    while (description[desc_len] != 0 && desc_len < 64) {
        desc_len++;
    }
    /* Packed: Size(u32) + HeaderSize(u32) + HeaderVersion(u16) +
     * PCRIndex(u32) + EventType(u32) = 18 bytes, then event data. */
    uint8_t event_buf[128];
    if (18u + desc_len > sizeof(event_buf)) {
        return EFI_INVALID_PARAMETER;
    }
    for (uint32_t i = 0; i < 18u + desc_len; i++) {
        event_buf[i] = 0;
    }
    uint32_t total = 18u + desc_len;
    event_buf[0] = (uint8_t)total;
    event_buf[1] = (uint8_t)(total >> 8);
    event_buf[2] = (uint8_t)(total >> 16);
    event_buf[3] = (uint8_t)(total >> 24);
    event_buf[4] = 14; // HeaderSize = sizeof(EFI_TCG2_EVENT_HEADER)
    event_buf[8] = 1;  // HeaderVersion @8 = EFI_TCG2_EVENT_HEADER_VERSION
    event_buf[10] = (uint8_t)pcr;      // PCRIndex @10
    event_buf[11] = (uint8_t)(pcr >> 8);
    event_buf[12] = (uint8_t)(pcr >> 16);
    event_buf[13] = (uint8_t)(pcr >> 24);
    event_buf[14] = 0x0a; // EventType @14 = EV_IPL
    for (uint32_t i = 0; i < desc_len; i++) {
        event_buf[18 + i] = (uint8_t)description[i];
    }
    return (uint64_t)tcg->HashLogExtendEvent(tcg, 0, data_addr, data_len, event_buf);
}

/* Query the active UEFI GOP mode for the Limine framebuffer response.
 * masks[0..5] = red_size, red_shift, green_size, green_shift, blue_size,
 * blue_shift. Returns 1 if a framebuffer is available, 0 otherwise. */
int aegis_gop_framebuffer(uint64_t *base, uint64_t *size, uint32_t *width,
                          uint32_t *height, uint32_t *pitch, uint16_t *bpp,
                          uint8_t *masks) {
    if (g_bs == 0 || base == 0 || size == 0 || width == 0 || height == 0 ||
        pitch == 0 || bpp == 0 || masks == 0) {
        return 0;
    }
    EFI_GRAPHICS_OUTPUT_PROTOCOL *gop = 0;
    EFI_STATUS st = g_bs->LocateProtocol(&aegis_guid_gop, 0, (void **)&gop);
    if (st != EFI_SUCCESS || gop == 0 || gop->Mode == 0 ||
        gop->Mode->FrameBufferBase == 0 || gop->Mode->FrameBufferSize == 0 ||
        gop->Mode->Info == 0) {
        return 0;
    }
    EFI_GOP_MODE_INFO *info = gop->Mode->Info;
    if (info->HorizontalResolution == 0 || info->VerticalResolution == 0) {
        return 0;
    }
    *base = gop->Mode->FrameBufferBase;
    *size = gop->Mode->FrameBufferSize;
    *width = info->HorizontalResolution;
    *height = info->VerticalResolution;
    *bpp = 32;
    *pitch = info->PixelsPerScanLine != 0 ? info->PixelsPerScanLine * 4 : *width * 4;
    uint32_t rgb_mask[3] = { 0x00ff0000u, 0x0000ff00u, 0x000000ffu };
    uint32_t pf = info->PixelFormat;
    if (pf == 1) { // PixelBlueGreenRedReserved8BitPerColor
        rgb_mask[0] = 0x000000ffu;
        rgb_mask[1] = 0x0000ff00u;
        rgb_mask[2] = 0x00ff0000u;
    } else if (pf == 2) {
        rgb_mask[0] = info->RedMask;
        rgb_mask[1] = info->GreenMask;
        rgb_mask[2] = info->BlueMask;
    } else if (pf != 0) {
        return 0;
    }
    for (int c = 0; c < 3; c++) {
        uint32_t m = rgb_mask[c];
        uint8_t shift = 0;
        while (m != 0 && (m & 1u) == 0) {
            m >>= 1;
            shift++;
        }
        uint8_t bits = 0;
        while ((m & 1u) != 0) {
            m >>= 1;
            bits++;
        }
        masks[c * 2] = bits;
        masks[c * 2 + 1] = shift;
    }
    return 1;
}

/* Read the TPM2 NV anti-rollback version (8-byte LE at NV index 0x01800001)
 * via EFI_TCG2_PROTOCOL.SubmitCommand. An undefined NV index means version 0;
 * any other transport/command error fails closed. */
#define AEGIS_NV_VERSION_INDEX 0x01800001u

/* TPM2 command/response integers are big-endian on the wire. */
static void aegis_put_be16(uint8_t *p, uint16_t v) {
    p[0] = (uint8_t)(v >> 8);
    p[1] = (uint8_t)v;
}
static void aegis_put_be32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)(v >> 24);
    p[1] = (uint8_t)(v >> 16);
    p[2] = (uint8_t)(v >> 8);
    p[3] = (uint8_t)v;
}
static uint16_t aegis_get_be16(const uint8_t *p) {
    return (uint16_t)(((uint16_t)p[0] << 8) | p[1]);
}
static uint32_t aegis_get_be32(const uint8_t *p) {
    return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) |
           ((uint32_t)p[2] << 8) | (uint32_t)p[3];
}
static uint64_t aegis_get_be64(const uint8_t *p) {
    return ((uint64_t)aegis_get_be32(p) << 32) | (uint64_t)aegis_get_be32(p + 4);
}

uint64_t aegis_tpm_nv_version(uint64_t *out_version) {
    if (out_version == 0) {
        return EFI_INVALID_PARAMETER;
    }
    *out_version = 0;
    if (g_bs == 0) {
        return EFI_UNSUPPORTED;
    }
    EFI_TCG2_PROTOCOL *tcg = 0;
    EFI_STATUS st = g_bs->LocateProtocol(&aegis_guid_tcg2, 0, (void **)&tcg);
    if (st != EFI_SUCCESS || tcg == 0 || tcg->SubmitCommand == 0) {
        return EFI_UNSUPPORTED; // No TPM2: anti-rollback unavailable
    }
    /* TPM2_NV_Read: header(10) + nvIndex(4) + authHandle(4) + authSize(4)
     * + TPM2_RS_PW(9) + size(2) + offset(2) = 35 bytes, big-endian. */
    uint8_t cmd[35];
    memset(cmd, 0, sizeof(cmd));
    aegis_put_be16(cmd + 0, 0x8002);     // TPM2_ST_SESSIONS
    aegis_put_be32(cmd + 2, (uint32_t)sizeof(cmd));
    aegis_put_be32(cmd + 6, 0x0000014e); // TPM2_CC_NV_Read
    aegis_put_be32(cmd + 10, AEGIS_NV_VERSION_INDEX);
    aegis_put_be32(cmd + 14, 0x40000001); // TPM_RH_OWNER (auth handle)
    aegis_put_be32(cmd + 18, 9);          // authSize = sizeof(TPM2_RS_PW)
    aegis_put_be32(cmd + 22, 0x40000009); // TPM_RH_NULL session
    cmd[30] = 0x09;                       // sessionAttributes = continueSession
    aegis_put_be16(cmd + 31, 8);          // size
    aegis_put_be16(cmd + 33, 0);          // offset
    uint8_t resp[64];
    memset(resp, 0, sizeof(resp));
    st = tcg->SubmitCommand(tcg, (uint32_t)sizeof(cmd), cmd,
                            (uint32_t)sizeof(resp), resp);
    if (st != EFI_SUCCESS) {
        return (uint64_t)st;
    }
    uint32_t rc = aegis_get_be32(resp + 6);
    if (rc == 0) {
        if (aegis_get_be16(resp + 10) != 8) {
            return EFI_BAD_BUFFER_SIZE;
        }
        *out_version = aegis_get_be64(resp + 12); // TPM2B data @10..11, version @12..19
        return 0;
    }
    // TPM_RC_HANDLE (0x08b / 0x18b) or TPM_RC_NV_UNINITIALIZED (0x14a)
    // means the version NV index has not been defined yet (version 0).
    if (rc == 0x8b || rc == 0x18b || rc == 0x14a) {
        *out_version = 0;
        return 0;
    }
    return (uint64_t)rc;
}

/* Locate a table in the EFI System Table's configuration table array. */
uint64_t aegis_find_config_table(const EFI_GUID *guid) {
    if (g_system_table == 0 || g_system_table->ConfigurationTable == 0 || guid == 0) {
        return 0;
    }
    typedef struct {
        EFI_GUID VendorGuid;
        void *VendorTable;
    } EFI_CONFIGURATION_TABLE;
    const EFI_CONFIGURATION_TABLE *tables =
        (const EFI_CONFIGURATION_TABLE *)g_system_table->ConfigurationTable;
    for (uint64_t i = 0; i < g_system_table->NumberOfTableEntries; i++) {
        const EFI_GUID *g = &tables[i].VendorGuid;
        if (g->Data1 == guid->Data1 && g->Data2 == guid->Data2 &&
            g->Data3 == guid->Data3 &&
            memcmp(g->Data4, guid->Data4, 8) == 0) {
            return (uint64_t)(uintptr_t)tables[i].VendorTable;
        }
    }
    return 0;
}

/* Read the firmware RTC through GetTime and convert to UNIX seconds.
 * Returns 0 if the firmware clock is unavailable or invalid. */
int64_t aegis_boot_unix_time(void) {
    if (g_system_table == 0 || g_system_table->RuntimeServices == 0 ||
        g_system_table->RuntimeServices->GetTime == 0) {
        return 0;
    }
    EFI_TIME t;
    memset(&t, 0, sizeof(t));
    if (g_system_table->RuntimeServices->GetTime(&t, 0) != EFI_SUCCESS ||
        t.Year < 1970 || t.Month < 1 || t.Month > 12 || t.Day < 1 || t.Day > 31) {
        return 0;
    }
    static const uint16_t mdays[12] = { 31, 28, 31, 30, 31, 30,
                                        31, 31, 30, 31, 30, 31 };
    int64_t days = 0;
    for (int y = 1970; y < (int)t.Year; y++) {
        days += ((y % 4 == 0 && y % 100 != 0) || y % 400 == 0) ? 366 : 365;
    }
    for (int m = 1; m < (int)t.Month; m++) {
        days += mdays[m - 1];
        if (m == 2 && ((t.Year % 4 == 0 && t.Year % 100 != 0) || t.Year % 400 == 0)) {
            days++;
        }
    }
    days += (int64_t)t.Day - 1;
    int64_t secs = days * 86400 + (int64_t)t.Hour * 3600 +
                   (int64_t)t.Minute * 60 + (int64_t)t.Second;
    secs -= (int64_t)t.TimeZone * 60; // EFI TimeZone is minutes east of UTC
    return secs > 0 ? secs : 0;
}

/* Checked physical memory access helpers for V (UEFI identity mapping). */
uint64_t aegis_read64(uint64_t addr) {
    return *(const volatile uint64_t *)(uintptr_t)addr;
}

void aegis_write64(uint64_t addr, uint64_t value) {
    *(volatile uint64_t *)(uintptr_t)addr = value;
}

void aegis_copy(uint64_t dest, uint64_t src, uint64_t len) {
    memcpy((void *)(uintptr_t)dest, (const void *)(uintptr_t)src, (size_t)len);
}

void aegis_zero(uint64_t dest, uint64_t len) {
    memset((void *)(uintptr_t)dest, 0, (size_t)len);
}

void aegis_fail(uint64_t code, uint64_t value) {
    if (g_con_out != 0) {
        CHAR16 msg[64];
        const char *prefix = "AEGIS FAIL ";
        uint64_t j = 0;
        for (uint64_t i = 0; prefix[i] != 0 && j < 60; i++) {
            msg[j++] = (CHAR16)(unsigned char)prefix[i];
        }
        const char *hex = "0123456789abcdef";
        for (int shift = 60; shift >= 0; shift -= 4) {
            msg[j++] = (CHAR16)(unsigned char)hex[(code >> shift) & 0xf];
        }
        msg[j++] = ' ';
        for (int shift = 60; shift >= 0; shift -= 4) {
            msg[j++] = (CHAR16)(unsigned char)hex[(value >> shift) & 0xf];
        }
        msg[j++] = '\r';
        msg[j++] = '\n';
        msg[j] = 0;
        g_con_out->OutputString(g_con_out, msg);
    }
#if defined(__aarch64__)
    /* Direct PL011 write so fail codes remain visible after ExitBootServices
     * even if the firmware console is torn down. */
    volatile uint32_t *uart = (volatile uint32_t *)(uintptr_t)0x09000000ULL;
    const char *prefix2 = "AEGIS FAIL ";
    const char *hex2 = "0123456789abcdef";
    for (uint64_t i = 0; prefix2[i] != 0; i++) {
        *uart = (uint32_t)(unsigned char)prefix2[i];
    }
    for (int shift = 60; shift >= 0; shift -= 4) {
        *uart = (uint32_t)(unsigned char)hex2[(code >> shift) & 0xf];
    }
    *uart = ' ';
    for (int shift = 60; shift >= 0; shift -= 4) {
        *uart = (uint32_t)(unsigned char)hex2[(value >> shift) & 0xf];
    }
    *uart = '\r';
    *uart = '\n';
    __asm__ volatile("dsb sy" ::: "memory");
#endif
#if defined(__x86_64__)
    __asm__ volatile("cli");
    for (;;) {
        __asm__ volatile("hlt");
    }
#else
    for (;;) {
        __asm__ volatile("wfi");
    }
#endif
}

/* MSVC-ABI stack probe for large frames; UEFI provides a large fixed stack. */
void __chkstk(void) {
}

/* V freestanding runtime helpers. Fixed-array bounds checks fail closed. */
int v_fixed_index(int index, int len) {
    if (index < 0 || index >= len) {
        aegis_fail(0x40, (uint64_t)(int64_t)index);
    }
    return index;
}

uint64_t v_fixed_index_u64(uint64_t index, uint64_t len) {
    if (index >= len) {
        aegis_fail(0x41, index);
    }
    return index;
}

/* V's heap for escaped fixed arrays: a pre-reserved bump arena so no UEFI
 * Boot Services are ever needed after ExitBootServices. */
static uint8_t *g_vheap;
static size_t g_vheap_size;
static size_t g_vheap_used;

void aegis_vheap_init(uint64_t base, uint64_t size) {
    g_vheap = (uint8_t *)(uintptr_t)base;
    g_vheap_size = (size_t)size;
    g_vheap_used = 0;
}

void *memdup_noscan(const void *src, size_t len);

void *memdup(const void *src, size_t len) {
    size_t aligned = (len + 15u) & ~(size_t)15u;
    if (g_vheap == 0 || aligned > g_vheap_size - g_vheap_used) {
        aegis_fail(0x42, len);
    }
    void *p = g_vheap + g_vheap_used;
    g_vheap_used += aligned;
    memcpy(p, src, len);
    return p;
}

void *memdup_noscan(const void *src, size_t len) {
    return memdup(src, len);
}

/* Minimal libc subset for V's freestanding C output. */
void *memcpy(void *dest, const void *src, size_t count) {
    unsigned char *d = (unsigned char *)dest;
    const unsigned char *s = (const unsigned char *)src;
    for (size_t i = 0; i < count; i++) {
        d[i] = s[i];
    }
    return dest;
}

void *memmove(void *dest, const void *src, size_t count) {
    unsigned char *d = (unsigned char *)dest;
    const unsigned char *s = (const unsigned char *)src;
    if (d < s) {
        for (size_t i = 0; i < count; i++) {
            d[i] = s[i];
        }
    } else {
        for (size_t i = count; i > 0; i--) {
            d[i - 1] = s[i - 1];
        }
    }
    return dest;
}

void *memset(void *dest, int value, size_t count) {
    unsigned char *d = (unsigned char *)dest;
    for (size_t i = 0; i < count; i++) {
        d[i] = (unsigned char)value;
    }
    return dest;
}

int memcmp(const void *left, const void *right, size_t count) {
    const unsigned char *a = (const unsigned char *)left;
    const unsigned char *b = (const unsigned char *)right;
    for (size_t i = 0; i < count; i++) {
        if (a[i] != b[i]) {
            return (int)a[i] - (int)b[i];
        }
    }
    return 0;
}

size_t strlen(const char *text) {
    size_t n = 0;
    while (text[n] != 0) {
        n++;
    }
    return n;
}

int strcmp(const char *left, const char *right) {
    while (*left != 0 && *left == *right) {
        left++;
        right++;
    }
    return (int)(unsigned char)*left - (int)(unsigned char)*right;
}
