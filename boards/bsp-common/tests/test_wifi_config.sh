#!/bin/sh
# Run 90_openmanet_wifi_config under busybox ash with a stub /sbin/wifi.
set -u
script=$(cd "$(dirname "$0")/.." && pwd)/files/uci-defaults/90_openmanet_wifi_config
fail=0
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/etc" "$t/sbin"
printf '#!/bin/sh\necho "$*" >> %s/calls\n' "$t" > "$t/sbin/wifi"
chmod +x "$t/sbin/wifi"
sed -e "s|/etc/board.json|$t/etc/board.json|" -e "s|/sbin/wifi|$t/sbin/wifi|" \
	"$script" > "$t/s"

run() { # name, expected calls
	: > "$t/calls"
	busybox ash -c '( . "$1" )' sh "$t/s"
	rc=$?
	if [ "$rc" = 0 ] && [ "$(cat "$t/calls")" = "$2" ]; then echo "PASS $1"
	else echo "FAIL $1: exit $rc, calls '$(cat "$t/calls")'"; fail=1; fi
}

run "no board.json" ""
echo '{}' > "$t/etc/board.json"
run "board.json present" "config"

exit $fail
