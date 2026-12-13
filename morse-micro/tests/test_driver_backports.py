#!/usr/bin/env python3
"""Run with a prepared mm6108 or mm8108 driver directory as the argument."""

from pathlib import Path
import subprocess
import sys
import tempfile

driver = Path(sys.argv[1])
mac = (driver / "mac.c").read_text()
header = (driver / "morse.h").read_text()


def extract(source, declaration):
    start = source.index(declaration)
    end = source.index("\n}", start) + 2
    return source[start:end] + (";\n" if declaration.startswith("enum ") else "\n")


stubs = r"""
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
typedef uint8_t u8;
typedef uint16_t __le16;
typedef uint32_t u32;
enum ieee80211_ac_numbers { IEEE80211_AC_VO, IEEE80211_AC_VI,
                            IEEE80211_AC_BE, IEEE80211_AC_BK };
struct morse_channel_info { u32 op_chan_freq_hz; u8 op_bw_mhz, pri_1mhz_chan_idx; };
struct morse {
    struct { struct morse_channel_info channel_info; } custom_configs;
    struct { int state; } hw_scan;
    bool in_scan;
    struct { struct { struct { int tx_count; } mcs0, mcs10; } mcs_stats_tbl; } debug;
};
struct morse_skb_rx_status { int morse_ratecode; __le16 freq_100khz; };
#define READ_ONCE(x) (x)
#define le16_to_cpu(x) (x)
#define KHZ100_TO_KHZ(x) ((x)*100u)
#define KHZ_TO_HZ(x) ((x)*1000u)
#define MHZ_TO_HZ(x) ((x)*1000000u)
#define ilog2(x) __builtin_ctz(x)
#define is_power_of_2(x) ((x) && !((x)&((x)-1)))
#define HW_SCAN_STATE_RUNNING 1
#define ieee80211_is_probe_req(fc) ((fc)==0x40)
#define MORSE_ERR(...) ((void)0)
enum dot11_bandwidth { DOT11_BANDWIDTH_1MHZ, DOT11_BANDWIDTH_2MHZ };
#define IEEE80211_TX_MAX_RATES 4
struct morse_skb_tx_info { struct { int morse_ratecode, count; } rates[4]; };
#define morse_ratecode_bw_index_get(x) ((x)>>4)
#define morse_ratecode_mcs_index_get(x) ((x)&15)
#define morse_ratecode_mcs_index_set(x,v) (*(x) = (v))
static int mcs10_mode;
"""

code = stubs + extract(header, "enum qos_tid_up_index {")
code += extract(header, "static inline enum ieee80211_ac_numbers dot11_tid_to_ac(")
for declaration in (
    "static u32 morse_calculate_operating_centre_frequency(",
    "static bool morse_off_channel_probe(",
    "enum morse_mac_mcs10_mode {",
    "static void morse_mac_apply_mcs10(",
    "u8 morse_mac_get_mcs10_mode(",
):
    code += extract(mac, declaration)

code += r"""
int main(void)
{
    const int queue[] = {2, 3, 3, 2, 1, 1, 0, 0};
    struct morse m = {0};
    struct morse_channel_info *ch = &m.custom_configs.channel_info;
    struct morse_skb_rx_status rx = {0};
    struct morse_skb_tx_info tx = {.rates = {{0, 3}, {16, 1}}};

    for (int tid = 0; tid < 8; tid++)
        assert(dot11_tid_to_ac(tid) == queue[tid]);

    ch->op_chan_freq_hz = 910000000;
    for (int bw = 1; bw <= 8; bw *= 2) {
        ch->op_bw_mhz = bw;
        for (int i = 0; i < bw; i++) {
            ch->pri_1mhz_chan_idx = i;
            rx.freq_100khz = 9100 - 5*bw + 5 + 10*i;
            assert(!morse_off_channel_probe(&m, 0x40, &rx));
            rx.freq_100khz += 10;
            assert(morse_off_channel_probe(&m, 0x40, &rx));
            assert(!morse_off_channel_probe(&m, 0x08, &rx));
        }
    }
    m.in_scan = true;
    assert(!morse_off_channel_probe(&m, 0x40, &rx));
    m.in_scan = false;
    rx.morse_ratecode = 16;
    assert(!morse_off_channel_probe(&m, 0x40, &rx));
    rx.morse_ratecode = 0;
    ch->op_bw_mhz = 0;
    assert(!morse_off_channel_probe(&m, 0x40, &rx));

    mcs10_mode = MCS10_MODE_AUTO;
    morse_mac_apply_mcs10(&m, &tx);
    assert(!morse_mac_get_mcs10_mode());
    assert(!tx.rates[0].morse_ratecode && tx.rates[0].count == 3);
    assert(!tx.rates[2].count && !tx.rates[3].count);
    mcs10_mode = MCS10_MODE_FORCED;
    morse_mac_apply_mcs10(&m, &tx);
    assert(morse_mac_get_mcs10_mode() == 1);
    assert(tx.rates[0].morse_ratecode == 10 && tx.rates[1].morse_ratecode == 16);
}
"""

with tempfile.TemporaryDirectory() as tmp:
    binary = Path(tmp) / "driver-test"
    subprocess.run(["cc", "-x", "c", "-o", binary, "-"], input=code, text=True, check=True)
    subprocess.run([binary], check=True)
print(f"{driver}: queue mapping, probe filtering and MCS10 passed")
