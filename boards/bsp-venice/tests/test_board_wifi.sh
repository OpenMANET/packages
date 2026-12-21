#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
board_script="${script_dir}/../files/board.d/03_openmanet_wifi"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# A small UCI model of the wireless config: key -> value.
declare -A UCI
board=gateworks,imx8mp-gw75xx-2x

board_name() { echo "$board"; }
board_config_update() { :; }
board_config_flush() { :; }
uci() {
	[[ "$1" == "-q" ]] && shift
	case "$1" in
		get) [[ -n "${UCI[$2]+set}" ]] && echo "${UCI[$2]}" ;;
		set) UCI[${2%%=*}]=${2#*=} ;;
		commit) ;;
	esac
}

radio() { # index, band, channel: the default AP OpenWrt 25.12's mac80211.uc writes
	UCI[wireless.radio$1]=wifi-device
	UCI[wireless.radio$1.type]=mac80211
	UCI[wireless.radio$1.band]=$2
	UCI[wireless.radio$1.channel]=$3
	UCI[wireless.default_radio$1]=wifi-iface
	UCI[wireless.default_radio$1.ssid]=OpenWrt
	UCI[wireless.default_radio$1.encryption]=none
	UCI[wireless.default_radio$1.disabled]=1
}

morse_radio() { # index: a HaLow radio as netifd-morse's detect_morse writes it
	UCI[wireless.radio$1]=wifi-device
	UCI[wireless.radio$1.type]=morse
	UCI[wireless.radio$1.band]=s1g
	UCI[wireless.radio$1.channel]=auto
	UCI[wireless.radio$1.disabled]=1
	UCI[wireless.default_radio$1]=wifi-iface
	UCI[wireless.default_radio$1.ssid]=halow
	UCI[wireless.default_radio$1.encryption]=sae
}

run() {
	# board_detect sources each board.d script in a subshell; run it the
	# same way here, but in this shell so the UCI model sees its changes.
	# shellcheck disable=SC1090
	source <(sed -e 's|^\. /lib/functions\.sh$|:|' \
		-e 's|^\. /lib/functions/uci-defaults\.sh$|:|' -e 's/^exit 0$/return 0/' \
		-e "s|/tmp/openmanet-restored-wireless|$tmp/marker|" "$board_script")
}

expect() { # name, key, value
	if [[ "${UCI[$2]-<unset>}" != "$3" ]]; then
		printf 'FAIL %s: %s is %s, want %s\n' "$1" "$2" "${UCI[$2]-<unset>}" "$3" >&2
		exit 1
	fi
}

# Fresh install: board.d runs before "wifi config" writes the wireless
# config, so there is nothing to change (as on OpenMANET 1.9).
UCI=()
run
[[ ${#UCI[@]} -eq 0 ]] || { echo "FAIL fresh: wrote ${!UCI[*]}" >&2; exit 1; }

# Existing radios: both APs enabled, with OpenMANET's channels and SSIDs.
UCI=(); radio 0 2g 1; radio 1 5g 100
run
expect "existing" wireless.radio0.channel 6
expect "existing" wireless.radio1.channel 36
expect "existing" wireless.radio1.country US
expect "existing" wireless.radio0.disabled 0
expect "existing" wireless.default_radio0.disabled 0
expect "existing" wireless.default_radio1.disabled 0
expect "existing" wireless.default_radio0.ssid openmanet
expect "existing" wireless.default_radio1.ssid openmanet_5g
expect "existing" wireless.default_radio1.encryption psk2
expect "existing" wireless.default_radio1.key openmanet

# A radio that is neither 2g nor 5g keeps its own channel.
UCI=(); radio 0 5g 100; radio 1 6g auto
run
expect "6g" wireless.radio1.channel auto

# A Morse HaLow radio is left alone.
UCI=(); radio 0 2g 1; morse_radio 1
run
expect "morse" wireless.default_radio0.ssid openmanet
expect "morse" wireless.radio1.channel auto
expect "morse" wireless.radio1.disabled 1
expect "morse" wireless.radio1.country '<unset>'
expect "morse" wireless.default_radio1.ssid halow
expect "morse" wireless.default_radio1.encryption sae

# Restored Wi-Fi is left alone.
UCI=(); radio 0 2g 1
touch "$tmp/marker"
run
expect "restored" wireless.default_radio0.ssid OpenWrt
rm "$tmp/marker"

# Other boards are left alone.
UCI=(); radio 0 2g 1
board=other,board
run
expect "other board" wireless.default_radio0.ssid OpenWrt

echo "PASS $(basename "$0") (venice)"
