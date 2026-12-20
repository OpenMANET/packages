#!/bin/sh
# Run 15_openmanet_tag_distfeeds under busybox ash against a temporary root.
set -u
script=$(cd "$(dirname "$0")/.." && pwd)/files/uci-defaults/15_openmanet_tag_distfeeds
fail=0
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
feeds=$t/etc/apk/repositories.d/distfeeds.list

run() {
	sed -e "s|^feeds=/etc/|feeds=$t/etc/|" "$script" > "$t/s"
	busybox ash "$t/s"
	rc=$?
	[ "$rc" = 0 ] || { echo "FAIL exit $rc"; fail=1; }
}
check() { # name, expected file
	if cmp -s "$2" "$feeds"; then echo "PASS $1"
	else echo "FAIL $1"; diff "$2" "$feeds"; fail=1; fi
}

# 1. The file base-files writes (include/feeds.mk FeedSourcesAppendAPK):
# target line, base, one line per feed, "# " before a feed built as =m.
mkdir -p "${feeds%/*}"
u=https://downloads.openwrt.org/releases/25.12.7
cat > "$feeds" <<EOF
$u/targets/bcm27xx/bcm2711/packages/packages.adb
$u/packages/aarch64_cortex-a72/base/packages.adb
$u/packages/aarch64_cortex-a72/openmanet/packages.adb
$u/packages/aarch64_cortex-a72/packages/packages.adb
# $u/packages/aarch64_cortex-a72/telephony/packages.adb
EOF
cat > "$t/want1" <<EOF
@openwrt $u/targets/bcm27xx/bcm2711/packages/packages.adb
@openwrt $u/packages/aarch64_cortex-a72/base/packages.adb
@openwrt $u/packages/aarch64_cortex-a72/openmanet/packages.adb
@openwrt $u/packages/aarch64_cortex-a72/packages/packages.adb
# $u/packages/aarch64_cortex-a72/telephony/packages.adb
EOF
run; check "base-files file tagged, comment kept" "$t/want1"

# 2. Second run (no change expected).
run; check "idempotent" "$t/want1"

# 3. Lines a user edited: own tag kept, blank line kept, indent dropped.
printf '@mine %s/a/packages.adb\n\n   %s/b/packages.adb\n' "$u" "$u" > "$feeds"
printf '@mine %s/a/packages.adb\n\n@openwrt %s/b/packages.adb\n' "$u" "$u" > "$t/want3"
run; check "user tag and blank line kept" "$t/want3"

# 4. File missing: nothing created.
rm -f "$feeds"
run
if [ -e "$feeds" ]; then echo "FAIL file missing"; fail=1; else echo "PASS file missing"; fi

exit $fail
