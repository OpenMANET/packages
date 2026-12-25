#!/bin/sh
# Run nanopi-r5c-morse-fix.init's boot() under busybox ash against a
# temporary root: morse-bundle's chipreset.sh must end up harmless and its
# rc.d link must be gone, on the first boot and on every later one.
set -u
init=$(cd "$(dirname "$0")/.." && pwd)/files/etc/init.d/nanopi-r5c-morse-fix.init
fail=0
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT

pass() { echo "PASS $1"; }
bad() { echo "FAIL $1"; fail=1; }

# The init script with its absolute paths moved under the temporary root,
# and a line that calls boot() the way rc.common does at boot.
sed -e "s|/morse/scripts|$t/morse/scripts|g" -e "s|/etc/rc.d|$t/etc/rc.d|g" \
	-e '1d' "$init" > "$t/init.sh"
echo boot >> "$t/init.sh"
run() { busybox ash "$t/init.sh" 2>"$t/err"; echo $? > "$t/rc"; }
rc() { [ "$(cat "$t/rc")" = "$2" ] && pass "$1" || bad "$1 (exit $(cat "$t/rc"): $(cat "$t/err"))"; }

stock() { # a stand-in for the stock script: it would take the storage away
	mkdir -p "$t/morse/scripts" "$t/etc/rc.d" "$t/etc/init.d"
	cat > "$t/morse/scripts/chipreset.sh" <<'EOT'
#!/bin/sh
echo -n fe2b0000.mmc > "$UNBIND"
exit 1
EOT
	chmod 755 "$t/morse/scripts/chipreset.sh"
	: > "$t/etc/init.d/morsechipreset"
	ln -sf ../init.d/morsechipreset "$t/etc/rc.d/S09morsechipreset"
}

# 1. First boot: the stock script is replaced and the boot link removed.
stock
run
rc "first boot: exit 0" 0
grep -q NANOPI-R5C "$t/morse/scripts/chipreset.sh" && pass "first boot: script replaced" || bad "first boot: script replaced"
[ -x "$t/morse/scripts/chipreset.sh" ] && pass "first boot: script executable" || bad "first boot: script executable"
[ ! -e "$t/etc/rc.d/S09morsechipreset" ] && [ ! -L "$t/etc/rc.d/S09morsechipreset" ] \
	&& pass "first boot: rc.d link removed" || bad "first boot: rc.d link removed"

# 2. The replacement does nothing: it exits 0 and unbinds no controller.
#    (procd already queued S09 for this boot, so it still runs once.)
UNBIND="$t/unbind" busybox ash "$t/morse/scripts/chipreset.sh"
[ $? = 0 ] && pass "replacement: exit 0" || bad "replacement: exit 0"
[ ! -e "$t/unbind" ] && pass "replacement: nothing unbound" || bad "replacement: nothing unbound"

# 3. Later boots: nothing changes.
cp "$t/morse/scripts/chipreset.sh" "$t/before"
run
rc "second boot: exit 0" 0
cmp -s "$t/before" "$t/morse/scripts/chipreset.sh" && pass "second boot: script unchanged" || bad "second boot: script unchanged"

# 4. After an upgrade put the stock script and its link back, the next boot
#    replaces them again.
stock
run
grep -q NANOPI-R5C "$t/morse/scripts/chipreset.sh" && [ ! -L "$t/etc/rc.d/S09morsechipreset" ] \
	&& pass "after upgrade: replaced again" || bad "after upgrade: replaced again"

# 5. An image without morse-bundle: no script is created.
rm -rf "${t:?}/morse" "${t:?}/etc"
mkdir -p "$t/etc/rc.d"
run
rc "no morse-bundle: exit 0" 0
[ ! -e "$t/morse/scripts/chipreset.sh" ] && pass "no morse-bundle: nothing created" || bad "no morse-bundle: nothing created"

exit $fail
