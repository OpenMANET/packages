#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
defaults_script="${script_dir}/../files/uci-defaults/94_openmanet_setup_wifi"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# A small UCI model of the wireless config: key -> value, sections in order.
declare -A UCI
declare -a order
board=bcm2711,mm8108-usb

board_name() { echo "$board"; }
iwinfo() { [[ "$*" == "nl80211 phyname path=platform/soc/mmc1" ]] && echo phy0; }
readlink() { echo /sys/bus/sdio/drivers/brcmfmac; }
config_load() { [[ "$1" == "wireless" ]]; }
config_get() { printf -v "$1" '%s' "${UCI[wireless.$2.$3]-}"; }
config_foreach() {
	local callback=$1 section_type=$2 section
	for section in "${order[@]}"; do
		[[ "${UCI[wireless.$section]-}" == "$section_type" ]] || continue
		"$callback" "$section"
	done
	return 0
}

uci() {
	[[ "$1" == "-q" ]] && shift
	case "$1" in
		get) [[ -n "${UCI[$2]+set}" ]] && echo "${UCI[$2]}" ;;
		batch)
			local cmd arg key value from to k
			while read -r cmd arg; do
				[[ -n "$cmd" ]] || continue
				key=${arg%%=*}; value=${arg#*=}; value=${value//\'/}
				case "$cmd" in
					set) UCI[$key]=$value ;;
					rename)
						from=${key#wireless.}; to=$value
						for k in "${!UCI[@]}"; do
							case "$k" in
								"wireless.$from") UCI[wireless.$to]=${UCI[$k]}; unset "UCI[$k]" ;;
								"wireless.$from".*) UCI[wireless.$to.${k#wireless.$from.}]=${UCI[$k]}; unset "UCI[$k]" ;;
							esac
						done
						order=("${order[@]/#$from/$to}") ;;
					commit) ;;
				esac
			done ;;
	esac
}

template() { # the default AP OpenWrt 25.12's mac80211.uc writes for a 2g radio
	UCI=(
		[wireless.radio0]=wifi-device [wireless.radio0.type]=mac80211
		[wireless.radio0.path]=platform/soc/mmc1 [wireless.radio0.band]=2g
		[wireless.radio0.channel]=1 [wireless.radio0.htmode]=HE20
		[wireless.default_radio0]=wifi-iface [wireless.default_radio0.device]=radio0
		[wireless.default_radio0.network]=lan [wireless.default_radio0.mode]=ap
		[wireless.default_radio0.ssid]=OpenWrt [wireless.default_radio0.encryption]=none
		[wireless.default_radio0.disabled]=1
	)
	order=(radio0 default_radio0)
}

run() {
	# shellcheck disable=SC1090
	source <(sed -e 's|^\. /lib/functions\.sh$|:|' -e 's/exit 0/return 0/' \
		-e "s|/sysupgrade.tgz|$tmp/sysupgrade.tgz|" \
		-e "s|/tmp/openmanet-restored-wireless|$tmp/marker|" "$defaults_script")
}

expect() { # name, key, value
	if [[ "${UCI[$2]-<unset>}" != "$3" ]]; then
		printf 'FAIL %s: %s is %s, want %s\n' "$1" "$2" "${UCI[$2]-<unset>}" "$3" >&2
		exit 1
	fi
}

# Fresh install: the template becomes the enabled OpenMANETSetup AP.
template
run
expect "fresh" wireless.openmanet_setup.disabled 0
expect "fresh" wireless.openmanet_setup.ssid OpenMANETSetup
expect "fresh" wireless.openmanet_setup.encryption psk2
expect "fresh" wireless.radio0.channel 6
expect "fresh" wireless.radio0.htmode HT20
expect "fresh" wireless.default_radio0 "<unset>"

# A template the user already enabled is left alone.
template
UCI[wireless.default_radio0.disabled]=0
run
expect "enabled template" wireless.default_radio0.ssid OpenWrt

# Restored Wi-Fi is left alone.
template
touch "$tmp/marker"
run
expect "restored" wireless.default_radio0.ssid OpenWrt
rm "$tmp/marker"

# Other boards are left alone.
template
board=bcm2711,raven
run
expect "other board" wireless.default_radio0.ssid OpenWrt
