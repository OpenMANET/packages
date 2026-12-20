#!/bin/sh
# Run openmanet-board-defaults under busybox ash against a temporary root.
set -u
script=$(cd "$(dirname "$0")/.." && pwd)/files/openmanet-board-defaults
fail=0
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
export IPKG_INSTROOT="$t"
bd=$t/usr/share/openmanet/board-defaults

pass() { echo "PASS $1"; }
bad() { echo "FAIL $1"; fail=1; }
same() { # name, file, expected file
	if cmp -s "$2" "$3"; then pass "$1"; else bad "$1"; diff "$3" "$2"; fi
}
run() { busybox ash "$script" "$@" 2>"$t/err"; echo $? > "$t/rc"; }
rc() { [ "$(cat "$t/rc")" = "$2" ] && pass "$1" || bad "$1 (exit $(cat "$t/rc"))"; }
owner() { # package, path, contents: install a packaged default and its sum
	mkdir -p "$t/lib/apk/packages" "$(dirname "$t$2")"
	printf '%s' "$3" > "$t$2"
	chmod 0600 "$t$2"
	echo "$2 $(sha256sum < "$t$2" | cut -d' ' -f1)" >> "$t/lib/apk/packages/$1.conffiles_static"
}
reset() {
	rm -rf "${t:?}/etc" "${t:?}/lib" "${t:?}/usr"
	mkdir -p "$bd/etc/config" "$bd/etc/openmanetd"
	printf "config gpsd 'core'\n\toption device 'auto'\n" > "$bd/etc/config/gpsd"
	printf "comms:\n  enable: true\n" > "$bd/etc/openmanetd/config.yml"
	owner gpsd /etc/config/gpsd "config gpsd 'core'
	option device '/dev/ttyAMA0'
"
	owner openmanetd /etc/openmanetd/config.yml "comms:
  enable: false
"
	# Another package's entries must not be matched by mistake.
	echo "/etc/config/gpsd.bak 0000" > "$t/lib/apk/packages/other.conffiles_static"
}

# 1. Fresh install: both files are the owners' defaults, so both are seeded
#    and keep the owner's mode.
reset
run
rc "fresh: exit 0" 0
same "fresh: gpsd seeded" "$t/etc/config/gpsd" "$bd/etc/config/gpsd"
same "fresh: config.yml seeded" "$t/etc/openmanetd/config.yml" "$bd/etc/openmanetd/config.yml"
[ "$(stat -c %a "$t/etc/config/gpsd")" = 600 ] && pass "fresh: mode kept" || bad "fresh: mode kept"

# 2. Second run (a later boot or a package upgrade): nothing changes.
cp "$t/etc/config/gpsd" "$t/before"
run
rc "again: exit 0" 0
same "again: gpsd unchanged" "$t/etc/config/gpsd" "$t/before"

# 3. An operator's edit, or a config sysupgrade restored, is kept.
reset
printf "config gpsd 'core'\n\toption device '/dev/ttyUSB0'\n" > "$t/etc/config/gpsd"
cp "$t/etc/config/gpsd" "$t/want"
run
rc "changed: exit 0" 0
same "changed: gpsd kept" "$t/etc/config/gpsd" "$t/want"
same "changed: other file still seeded" "$t/etc/openmanetd/config.yml" "$bd/etc/openmanetd/config.yml"

# 4. The owner records no sum for the file: leave it.
reset
rm "$t/lib/apk/packages/openmanetd.conffiles_static"
cp "$t/etc/openmanetd/config.yml" "$t/want"
run
rc "no sum: exit 0" 0
same "no sum: config.yml kept" "$t/etc/openmanetd/config.yml" "$t/want"

# 5. The file is missing: create it, readable by root only.
reset
rm -r "$t/etc/openmanetd"
run
rc "missing: exit 0" 0
same "missing: config.yml created" "$t/etc/openmanetd/config.yml" "$bd/etc/openmanetd/config.yml"
[ "$(stat -c %a "$t/etc/openmanetd/config.yml")" = 600 ] && pass "missing: mode 600" || bad "missing: mode 600"

# 6. A named path without a board default fails, the others still run.
reset
run /etc/config/nothing /etc/config/gpsd
rc "unknown path: exit 1" 1
grep -q "no board default for /etc/config/nothing" "$t/err" && pass "unknown path: reported" || bad "unknown path: reported"
same "unknown path: gpsd still seeded" "$t/etc/config/gpsd" "$bd/etc/config/gpsd"
grep -q "enable: false" "$t/etc/openmanetd/config.yml" && pass "named paths only" || bad "named paths only"

# 7. A board with no defaults (empty or missing directory) does nothing.
reset
rm -r "${t:?}/usr"
cp "$t/etc/config/gpsd" "$t/want"
run
rc "no defaults: exit 0" 0
same "no defaults: gpsd kept" "$t/etc/config/gpsd" "$t/want"

exit $fail
