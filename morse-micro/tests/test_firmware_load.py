#!/usr/bin/env python3
"""Test the prepared MM8108 firmware loader with two simulated segments.

Usage: python3 test_firmware_load.py /path/to/prepared/mm8108-driver-2.2.3
"""
from pathlib import Path
import subprocess
import sys
import tempfile

source = (Path(sys.argv[1]) / 'firmware.c').read_text()
start = source.index('static int morse_firmware_load(')
loader = source[start:source.index('\n}', start) + 2]

stubs = r'''
#include <assert.h>
#include <elf.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char u8;
typedef unsigned u32;
typedef Elf32_Ehdr morse_elf_ehdr;
typedef Elf32_Phdr morse_elf_phdr;
typedef Elf32_Shdr morse_elf_shdr;
struct cfg { void (*set_security_manifest_ptr)(void *, unsigned); };
struct morse { struct cfg *cfg; };
struct firmware { u8 *data; unsigned size; };

static int writes, fail_at, boots, frees;
#define devm_kmalloc(d,n,g) malloc(n)
#define devm_kfree(d,p) (frees++, free(p))
#define ROUND_BYTES_TO_WORD(x) (((x)+3)&~3)
#define MORSE_ERR(...)
#define get_file_header(d,h) (memcpy(h,d,sizeof(*h)),0)
#define get_section_header(d,h,s,i) (memset(s,0,sizeof(*s)),0)
#define le32_to_cpu(x) (x)
#define __force
#define __le32 unsigned
#define IFLASH_BASE_ADDR 123
#define DFLASH_BASE_ADDR 124
#define morse_claim_bus(m)
#define morse_release_bus(m)
#define morse_dm_write(...) (++writes == fail_at ? -EIO : 0)
#define morse_set_boot_addr(...) (++boots, 0)
'''

test = r'''
int main(void)
{
    struct {
        morse_elf_ehdr header;
        morse_elf_phdr segments[2];
        u8 payload[16];
    } image = {0};
    struct firmware fw = { (u8 *)&image, sizeof(image) };
    image.header.e_entry = 10;
    image.header.e_phnum = 2;
    image.header.e_phoff = (u8 *)image.segments - fw.data;
    image.header.e_phentsize = sizeof(morse_elf_phdr);
    for (int i = 0; i < 2; ++i) {
        image.segments[i].p_type = PT_LOAD;
        image.segments[i].p_offset = image.payload - fw.data + 4*i;
        image.segments[i].p_filesz = image.segments[i].p_memsz = 4;
    }

    for (fail_at = 0; fail_at <= 2; ++fail_at) {
        boots = writes = frees = 0;
        int ret = morse_firmware_load(NULL, &fw);
        assert(ret == (fail_at ? -EIO : 0));
        assert(writes == (fail_at ? fail_at : 2));
        assert(boots == !fail_at);
        assert(frees == 1);
    }
}
'''

with tempfile.TemporaryDirectory() as tmp:
    binary = Path(tmp) / 'firmware_load'
    subprocess.run(['cc', '-x', 'c', '-o', binary, '-'],
                   input=stubs + loader + test, text=True, check=True)
    subprocess.run([binary], check=True)
print('Firmware loader regression tests passed')
