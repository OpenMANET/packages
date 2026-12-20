#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
defaults_script="${script_dir}/../files/uci-defaults/98-disable-duplicate-morse-wifi"

# A small UCI model: section -> type, device type, path, iface device.
declare -A stype dtype dpath idev
declare -a order uci_calls

config_load() { [[ "$1" == "wireless" ]]; }

config_foreach() {
	local callback=$1 section_type=$2 section
	shift 2
	for section in "${order[@]}"; do
		[[ "${stype[$section]}" == "$section_type" ]] || continue
		"$callback" "$section" "$@"
	done
	return 0
}

config_get() {
	local value=
	case "$3" in
		type) value=${dtype[$2]-} ;;
		path) value=${dpath[$2]-} ;;
		device) value=${idev[$2]-} ;;
	esac
	printf -v "$1" '%s' "$value"
}

uci() {
	[[ "$1" == "-q" ]] && shift
	uci_calls+=("$*")
}

device() { order+=("$1"); stype[$1]=wifi-device; dtype[$1]=$2; dpath[$1]=$3; }
iface() { order+=("$1"); stype[$1]=wifi-iface; idev[$1]=$2; }

run_case() { # name, expected UCI calls...
	local name=$1
	shift
	uci_calls=()
	# shellcheck disable=SC1090
	source <(sed -e 's|^\. /lib/functions\.sh$|:|' -e 's/^exit 0$/return 0/' \
		"$defaults_script")
	if [[ "${uci_calls[*]}" != "$*" ]]; then
		printf 'FAIL %s: unexpected UCI calls:\n' "$name" >&2
		printf '  %s\n' "${uci_calls[@]}" >&2
		exit 1
	fi
	order=()
}

# The mac80211 device on the Morse chip's path goes, with its interface.
device radio0 mac80211 platform/soc/X
iface default_radio0 radio0
device radio1 morse platform/soc/X
iface default_radio1 radio1
device radio2 mac80211 platform/soc/Y
iface default_radio2 radio2
run_case "duplicate of a Morse device" \
	'delete wireless.default_radio0' 'delete wireless.radio0' 'commit wireless'

# One phy with two radios: 25.12 writes two mac80211 devices, same path.
device radio0 mac80211 platform/soc/Z
iface default_radio0 radio0
device radio1 mac80211 platform/soc/Z
iface default_radio1 radio1
run_case "multi-radio phy, no Morse device"

# Both mac80211 devices on the Morse path go; a pair elsewhere stays.
device radio0 mac80211 P
device radio1 mac80211 P
device radio2 morse P
device radio3 mac80211 Q
device radio4 mac80211 Q
run_case "two duplicates and an unrelated pair" \
	'delete wireless.radio0' 'delete wireless.radio1' 'commit wireless'
