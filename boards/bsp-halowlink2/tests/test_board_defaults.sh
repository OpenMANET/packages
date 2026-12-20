#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
defaults_script="${script_dir}/../files/uci-defaults/99_halowlink2_defaults"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# A small UCI model of the wireless config: key -> value.
declare -A UCI
board=morse,halowlink2

board_name() { echo "$board"; }
uci() {
	[[ "$1" == "-q" ]] && shift
	case "$1" in
		get) [[ -n "${UCI[$2]+set}" ]] && echo "${UCI[$2]}" ;;
		set) UCI[${2%%=*}]=${2#*=} ;;
		batch) cat >/dev/null ;;
		commit) ;;
	esac
}
config_load() { :; }
config_get() { # var, section, option
	printf -v "$1" '%s' "${UCI[wireless.$2.$3]-}"
}
config_foreach() { # function, type
	local key
	for key in "${!UCI[@]}"; do
		[[ "$key" == wireless.* && "$key" != wireless.*.* &&
			"${UCI[$key]}" == "$2" ]] && "$1" "${key#wireless.}"
	done
	return 0
}

templates() {
	# radio0: the 2.4 GHz AP OpenWrt 25.12's mac80211.uc writes.
	UCI[wireless.radio0]=wifi-device
	UCI[wireless.radio0.type]=mac80211
	UCI[wireless.default_radio0]=wifi-iface
	UCI[wireless.default_radio0.ssid]=OpenWrt
	UCI[wireless.default_radio0.encryption]=none
	UCI[wireless.default_radio0.disabled]=1
	# radio1: the HaLow AP netifd-morse's detect_morse writes.
	UCI[wireless.radio1]=wifi-device
	UCI[wireless.radio1.type]=morse
	UCI[wireless.radio1.disabled]=1
	UCI[wireless.default_radio1]=wifi-iface
	UCI[wireless.default_radio1.ssid]=MorseMicro
	UCI[wireless.default_radio1.encryption]=sae
	UCI[wireless.default_radio1.key]=12345678
}

run() {
	# shellcheck disable=SC1090
	source <(sed -e 's|^\. /lib/functions\.sh$|:|' -e 's/exit 0/return 0/' \
		-e "s|/tmp/openmanet-restored-wireless|$tmp/marker|" "$defaults_script")
}

expect() { # name, key, value
	if [[ "${UCI[$2]-<unset>}" != "$3" ]]; then
		printf 'FAIL %s: %s is %s, want %s\n' "$1" "$2" "${UCI[$2]-<unset>}" "$3" >&2
		exit 1
	fi
}

# Fresh install: the board BCF, and the 2.4 GHz AP enabled with psk2.
UCI=(); templates
run
expect "fresh" wireless.radio1.bcf bcf_mm_hl2_ext.bin
expect "fresh" wireless.radio0.disabled 0
expect "fresh" wireless.default_radio0.disabled 0
expect "fresh" wireless.default_radio0.ssid openmanet
expect "fresh" wireless.default_radio0.encryption psk2
expect "fresh" wireless.default_radio0.key openmanet
expect "fresh" wireless.default_radio1.encryption sae

# The HaLow AP is enabled too, and keeps SAE.
expect "fresh" wireless.radio1.disabled 0
expect "fresh" wireless.default_radio1.disabled 0
expect "fresh" wireless.default_radio1.ssid openmanet
expect "fresh" wireless.default_radio1.key openmanet

# Restored Wi-Fi keeps its BCF and its interfaces.
UCI=(); templates
UCI[wireless.radio1.bcf]=custom.bin
touch "$tmp/marker"
run
expect "restored" wireless.radio1.bcf custom.bin
expect "restored" wireless.default_radio0.ssid OpenWrt
expect "restored" wireless.default_radio0.disabled 1

# Restored Wi-Fi without a BCF gets the board BCF.
UCI=(); templates
run
expect "restored, no BCF" wireless.radio1.bcf bcf_mm_hl2_ext.bin
expect "restored, no BCF" wireless.default_radio0.ssid OpenWrt
rm "$tmp/marker"

# Other boards are left alone.
UCI=(); templates
board=other,board
run
expect "other board" wireless.radio1.bcf "<unset>"
expect "other board" wireless.default_radio0.ssid OpenWrt
