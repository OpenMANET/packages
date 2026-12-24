#!/usr/bin/env python3
"""Run the patched USB transfer functions with a simulated completion callback.

Usage: python3 test_usb_recovery.py /path/to/prepared/mm8108-driver-2.3.1
"""
import pathlib
import subprocess
import sys
import tempfile

source = (pathlib.Path(sys.argv[1]) / 'usb.c').read_text()


def function(name):
    start = source.index('static ' + name + '(')
    return source[start:source.index('\n}', start) + 2]


stubs = r'''
#include <assert.h>
#include <errno.h>
#include <stddef.h>
#include <string.h>
#include <sys/types.h>
typedef unsigned int u32;
typedef unsigned char u8;
enum { MORSE_EP_CMD, MORSE_EP_MEM_RD, MORSE_EP_MEM_WR };
struct urb {
    void *context;
    void (*callback)(struct urb *);
    int status, active, transfer_flags;
};
struct morse_usb_endpoint { struct urb *urb; char buffer[64]; };
struct morse { void *drv_priv; };
struct morse_usb {
    struct morse *interface;
    struct morse_usb_endpoint endpoints[3];
    int ongoing_cmd, ongoing_rw, errors;
};
struct morse_usb_command { u32 dir, address, length; };
#define usb_get_intfdata(iface) (iface)
#define MORSE_USB_READ 1
#define MORSE_USB_WRITE 2
#define URB_NO_TRANSFER_DMA_MAP 1
#define cpu_to_le32(x) (x)
#define lockdep_assert_held(x)
#define mutex_lock(x)
#define mutex_unlock(x)
#define wake_up(x)
#define test_bit(bit, flags) ((bit) == MORSE_USB_FLAG_ATTACHED)
#define MORSE_USB_FLAG_ATTACHED 1
#define MORSE_USB_FLAG_SUSPENDED 2
#define MORSE_USB_DBG(...)
#define MORSE_USB_ERR(...)
#define morse_usb_buff_log(...)
#define usb_fill_bulk_urb(u, dev, pipe, buf, len, cb, ctx) do { \
    (u)->callback = (cb); (u)->context = (ctx); \
} while (0)
static int submits, kills, fault_phase, wait_result, command_status;
static struct urb *pending;
static int submit(struct urb *u) {
    if (u->active) return -EBUSY;
    pending = u;
    u->active = 1;
    submits++;
    return 0;
}
static void finish(struct urb *u, int status) {
    assert(u == pending && u->active);
    u->active = 0;
    u->status = status;
    u->callback(u);
}
static int simulate_wait(void) {
    if (submits == fault_phase) return wait_result;
    finish(pending, submits == 1 ? command_status : 0);
    return 1;
}
static void usb_kill_urb(struct urb *u) {
    kills++;
    finish(u, -ENOENT);
}
#define usb_submit_urb(u, flags) submit(u)
#define wait_event_interruptible_timeout(q, condition, timeout) simulate_wait()
'''

tests = r'''
int main(void) {
    struct urb urbs[3] = {0};
    struct morse_usb usb = {0};
    struct morse dev = { .drv_priv = &usb };
    usb.interface = &dev;
    for (int i = 0; i < 3; i++) usb.endpoints[i].urb = &urbs[i];
    u8 data[8] = {0};
    for (int write = 0; write <= 1; write++) {
        int (*transfer)(struct morse_usb *, u32, u8 *, ssize_t) =
            write ? morse_usb_mem_write : morse_usb_mem_read;
        for (int err = 0; err < 2; err++) {
            submits = kills = 0;
            command_status = err ? -EPROTO : -EPIPE;
            assert(transfer(&usb, 0, data, 8) == command_status);
            assert(submits == 1 && !kills);
        }
        command_status = 0;
        for (int phase = 1; phase <= 2; phase++) {
            for (int interrupted = 0; interrupted <= 1; interrupted++) {
                submits = kills = 0;
                fault_phase = phase;
                wait_result = interrupted ? -512 : 0; /* -ERESTARTSYS or timeout */
                int result = transfer(&usb, 0, data, 8);
                assert(interrupted ? result == -512 : result < 0);
                assert(kills == 1 && submits == phase && !pending->active);
                assert(!usb.ongoing_rw && !usb.ongoing_cmd);
                submits = kills = fault_phase = 0;
                assert(transfer(&usb, 0, data, 8) == 8);
                assert(submits == 2 && !kills);
            }
        }
    }
}
'''
functions = [function(name) for name in (
    'void morse_usb_cmd_callback', 'int morse_usb_cmd',
    'void morse_usb_mem_rw_callback', 'int morse_usb_mem_read',
    'int morse_usb_mem_write')]
with tempfile.TemporaryDirectory() as tmp:
    binary = pathlib.Path(tmp) / 'usb-test'
    subprocess.run(['cc', '-std=c11', '-Wall', '-Werror', '-x', 'c', '-',
                    '-o', binary], input='\n'.join([stubs, *functions, tests]),
                   text=True, check=True)
    subprocess.run([binary], check=True)
print('USB read/write error propagation, cancellation and reuse passed')
