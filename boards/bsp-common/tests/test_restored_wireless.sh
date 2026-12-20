#!/usr/bin/env bash
set -euo pipefail

boards=$(cd "$(dirname "$0")/../.." && pwd)
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
mkdir -p "$root"/{etc/config,etc/uci-defaults,tmp/sysinfo}
printf 'configured radio\n' > "$root/etc/config/wireless"

# Exercise the production preinit hook with the same filenames and archive
# formats as OpenWrt. Redirect absolute paths into this disposable root.
run_hook() (
	INITRAMFS=
	boot_hook_add() { "$2"; }
	source <(sed -e "s|/tmp/|$root/tmp/|g" -e "s|/etc/|$root/etc/|g" \
		-e "s|/sysupgrade.tgz|$root/sysupgrade.tgz|g" \
		"$boards/bsp-common/files/preinit/81_openmanet_restored_wireless")
)

vendor="$root/etc/uci-defaults/95-morse-wireless-defaults"
marker="$root/tmp/openmanet-restored-wireless"
# The marker applies on every board (1.9 limited it to bcm2710/bcm2711).
for board in bcm2711,raven bcm2711,mm6108-spi bcm2710,mm6108-spi \
	gateworks,imx8mm-gw75xx-0x morse,halowlink2 heltec,ht-hd01-v2; do
	for backup in factory gzip plain partial; do
		rm -f "$marker" "$root/sysupgrade.tgz" "$root/tmp/sysupgrade.tar"
		printf '%s\n' "$board" > "$root/tmp/sysinfo/board_name"
		touch "$vendor"
		case "$backup" in
			gzip) tar czf "$root/sysupgrade.tgz" -C "$root" etc/config/wireless ;;
			plain) tar cf "$root/tmp/sysupgrade.tar" -C "$root" ./etc/config/wireless ;;
			partial) tar czf "$root/sysupgrade.tgz" -C "$root" tmp/sysinfo/board_name ;;
		esac
		run_hook
		if [[ $backup == gzip || $backup == plain ]]; then
			[[ -f $marker && ! -e $vendor ]]
		else
			[[ ! -e $marker && -f $vendor ]]
		fi
	done
done

# Replay a saved HaLow configuration. Only missing board-specific hardware
# parameters may be filled in during an upgrade.
touch "$marker" "$root/mm6108"
for hardware in saved missing; do
	log="$root/uci-log"
	: > "$log"
	(
		board_name() { echo bcm2711,mm6108-spi; }
		config_get() { printf -v "$1" '%s' morse; }
		config_load() { :; }
		config_foreach() { "$1" halow; }
		uci() {
			[[ $1 != -q ]] || shift
			case "$1" in
				get) [[ $hardware == saved ]] ;;
				set) echo "$2" >> "$log" ;;
				commit) : ;;
			esac
		}
		source <(sed -e '/^\. \/lib\/functions.sh$/d' \
			-e "s|/tmp/openmanet-restored-wireless|$marker|g" \
			-e "s|/etc/modules.d/mm6108|$root/mm6108|g" \
			"$boards/bsp-common/files/uci-defaults/99_morse_radio_defaults")
	)
	if [[ $hardware == saved ]]; then
		[[ ! -s $log ]]
	else
		diff -u <(printf '%s\n' 'wireless.halow.enable_ext_xtal_init=1' \
			'wireless.halow.bcf=bcf_fgh100mhaamd.bin') "$log"
	fi
done
