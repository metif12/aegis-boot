/* SPDX-License-Identifier: MIT
 * Declarations only: V's generated C contains unused static eprintf helpers
 * that are discarded by --gc-sections / /opt:ref. Do not call them. */
#ifndef AEGIS_STDIO_H
#define AEGIS_STDIO_H
typedef struct AEGIS_unused_FILE FILE;
extern FILE *stdout;
extern FILE *stderr;
int fflush(FILE *);
int fprintf(FILE *, const char *, ...);
#endif
