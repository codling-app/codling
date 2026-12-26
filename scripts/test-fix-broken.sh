#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Checks, with a real apt, the helper's --fix-broken (simulate, download and
# apply in Helper/codling-helper.c), for a device where installed packages
# are missing what they need, as after an install that stopped half way:
#
#   1. apt refuses any other change, and says so in words Codling recognizes
#      (the "broken-installed" diagnosis in AptDiagnostics);
#   2. simulate --fix-broken works out the fix: it installs the newer
#      dependency a source offers, and removes the package whose dependency
#      no source has;
#   3. with a package as well, apt still refuses: it fixes only with no
#      other change, which is why Codling reviews the fix alone and keeps
#      what is queued for after it;
#   4. an unknown option is refused before apt runs, by simulate, download
#      and apply.
#
# Needs apt and a C compiler, as on Ubuntu. Runs without root.

set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

failures=0
checks=0
expect_text() {
    checks=$((checks + 1))
    if ! grep -qF -- "$1" "$work/out"; then
        failures=$((failures + 1))
        echo "not ok: $2" >&2
        sed 's/^/  /' "$work/out" >&2
    fi
}
expect_no_text() {
    checks=$((checks + 1))
    if grep -qF -- "$1" "$work/out"; then
        failures=$((failures + 1))
        echo "not ok: $2" >&2
        sed 's/^/  /' "$work/out" >&2
    fi
}
expect_status() {
    checks=$((checks + 1))
    if [ "$1" != "$2" ]; then
        failures=$((failures + 1))
        echo "not ok: $3 (expected status $2, got $1)" >&2
    fi
}

cc -std=gnu11 -Wall -Wextra -Werror -Wno-format-truncation -I"$here/Helper" -o "$work/driver" \
    "$here/Helper/tests/apt_output_driver.c" "$here/Helper/repack.c" "$here/Helper/sha256.c"

# The jailbreak root the helper finds itself in, with the system's apt-get.
root="$work/root"
mkdir -p "$root/Applications/Codling.app" "$root/usr/bin"
touch "$root/Applications/Codling.app/codling-helper"
ln -s "$(command -v apt-get)" "$root/usr/bin/apt-get"

# apt's state: hello-tweak needs libhello 2.0 but 1.0 is installed, and
# orphan-tweak needs gone-lib, which nothing installed or offered provides.
# The source offers libhello 2.0 and other-tweak.
state="$work/state"
mkdir -p "$state/etc/apt/apt.conf.d" "$state/etc/apt/preferences.d" "$state/etc/apt/sources.list.d" \
    "$state/var/lib/apt/lists/partial" "$state/var/cache/apt/archives/partial" "$state/var/lib/dpkg" "$state/repo"
cat > "$state/var/lib/dpkg/status" <<'STATUS'
Package: libhello
Status: install ok installed
Version: 1.0
Architecture: all
Description: Test.

Package: hello-tweak
Status: install ok installed
Version: 1.0
Architecture: all
Depends: libhello (>= 2.0)
Description: Test.

Package: orphan-tweak
Status: install ok installed
Version: 1.0
Architecture: all
Depends: gone-lib
Description: Test.

STATUS
record() {
    printf 'Package: %s\nVersion: %s\nArchitecture: all\nFilename: ./%s_%s.deb\nSize: 1\nDescription: Test.\n\n' \
        "$1" "$2" "$1" "$2"
}
{ record libhello 2.0; record other-tweak 1.0; } > "$state/repo/Packages"
printf 'deb [trusted=yes] file:%s/repo ./\n' "$state" > "$state/etc/apt/sources.list"
cat > "$work/apt.conf" <<CONF
Dir "$state/";
Dir::State::status "$state/var/lib/dpkg/status";
Debug::NoLocking "true";
APT::Sandbox::User "$(id -un)";
Acquire::Languages "none";
CONF
APT_CONFIG="$work/apt.conf" apt-get update -q=1 > "$work/update.out" 2>&1

run() {
    status=0
    "$work/driver" "$root" "$work/apt.conf" "$@" > "$work/out" 2>&1 || status=$?
}

# 1. Any other change is refused.
run simulate +other-tweak
expect_text '"status":100' "apt refuses a change while packages are broken"
expect_text 'fix-broken install' "apt says to fix the broken packages, as Codling recognizes"
expect_no_text 'Inst other-tweak' "nothing is installed"

# 2. The fix alone.
run simulate --fix-broken
expect_status "$status" 0 "simulate --fix-broken runs"
expect_text '"status":0' "apt works out the fix"
expect_text 'Inst libhello [1.0] (2.0' "the fix installs the newer libhello"
expect_text 'Remv orphan-tweak [1.0]' "the fix removes the package whose dependency no source has"
expect_no_text 'Remv hello-tweak' "the fix keeps hello-tweak"

# 3. The fix with a package.
run simulate --fix-broken +other-tweak
expect_text '"status":100' "apt does not fix and install together"
expect_no_text 'Inst other-tweak' "the package waits for its own review"

# 4. Unknown options.
for command in simulate download apply; do
    run "$command" --fix-everything +other-tweak
    expect_status "$status" 64 "$command refuses an unknown option"
    expect_no_text 'Inst ' "apt does not run for $command with an unknown option"
done

echo "$((checks - failures)) of $checks checks passed"
[ "$failures" -eq 0 ]
