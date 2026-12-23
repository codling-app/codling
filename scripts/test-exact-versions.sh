#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Checks, with a real apt, that the helper installs the version Codling
# names, as Sileo does, when a source apt ranks higher offers another:
# Procursus pins its own packages at 1001, so `apt-get install
# preferenceloader` takes its 2.2.6-1 although BigBoss offers 2.2.8.
#
#   1. +package=version installs that version; +package alone takes apt's
#      choice, as before;
#   2. =package=version installs the version installed again, where
#      =package alone would go back to the pinned version;
#   3. with the newer version installed, installing another package leaves
#      it as it is;
#   4. an install or reinstall with a version that is not valid is refused
#      before apt runs.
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
    if ! grep -qF -- "$1" "$2"; then
        failures=$((failures + 1))
        echo "not ok: $3" >&2
        sed 's/^/  /' "$2" >&2
    fi
}
expect_no_text() {
    checks=$((checks + 1))
    if grep -qF -- "$1" "$2"; then
        failures=$((failures + 1))
        echo "not ok: $3" >&2
        sed 's/^/  /' "$2" >&2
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

record() {
    printf 'Package: %s\nVersion: %s\nArchitecture: all\nFilename: ./%s_%s.deb\nSize: 1\nDescription: Test.\n\n' \
        "$1" "$2" "$1" "$2"
}

# An apt state with the given dpkg status and two sources: one that stands
# in for Procursus, pinned at 1001, with PreferenceLoader 2.2.6-1, and one
# for BigBoss with 2.2.8.
make_state() {
    state="$work/$1"
    mkdir -p "$state/etc/apt/apt.conf.d" "$state/etc/apt/preferences.d" "$state/etc/apt/sources.list.d" \
        "$state/var/lib/apt/lists/partial" "$state/var/cache/apt/archives/partial" "$state/var/lib/dpkg" \
        "$state/procursus" "$state/bigboss"
    cat > "$state/var/lib/dpkg/status"
    { record preferenceloader 2.2.6-1; record hello-tweak 1.0; } > "$state/procursus/Packages"
    record preferenceloader 2.2.8 > "$state/bigboss/Packages"
    {
        printf 'deb [trusted=yes] file:%s/procursus ./\n' "$state"
        printf 'deb [trusted=yes] file:%s/bigboss ./\n' "$state"
    } > "$state/etc/apt/sources.list"
    printf 'Package: preferenceloader\nPin: version 2.2.6-1\nPin-Priority: 1001\n' \
        > "$state/etc/apt/preferences.d/procursus"
    cat > "$work/$1.conf" <<CONF
Dir "$state/";
Dir::State::status "$state/var/lib/dpkg/status";
Debug::NoLocking "true";
APT::Sandbox::User "$(id -un)";
Acquire::Languages "none";
CONF
    APT_CONFIG="$work/$1.conf" apt-get update -q=1 > "$work/update.out" 2>&1
}

simulate() {
    name=$1
    shift
    status=0
    "$work/driver" "$root" "$work/$name.conf" simulate "$@" > "$work/out" 2>&1 || status=$?
}

# 1. PreferenceLoader is not installed.
make_state fresh <<'STATUS'
Package: firmware
Status: install ok installed
Version: 26.0
Architecture: all
Description: Test.

STATUS
simulate fresh +preferenceloader
expect_text 'Inst preferenceloader (2.2.6-1' "$work/out" "without a version, apt takes the pinned 2.2.6-1"
simulate fresh +preferenceloader=2.2.8
expect_text '"status":0' "$work/out" "an install of a named version is simulated"
expect_text 'Inst preferenceloader (2.2.8' "$work/out" "with a version, apt installs 2.2.8 over the pin"

# 2. and 3. BigBoss's 2.2.8 is installed.
make_state upgraded <<'STATUS'
Package: preferenceloader
Status: install ok installed
Version: 2.2.8
Architecture: all
Description: Test.

STATUS
simulate upgraded =preferenceloader=2.2.8
expect_text '"status":0' "$work/out" "a reinstall of a named version is simulated"
expect_text 'Inst preferenceloader [2.2.8] (2.2.8' "$work/out" "the version installed is installed again"
expect_no_text '2.2.6-1' "$work/out" "the reinstall does not go back to the pinned version"
simulate upgraded =preferenceloader
expect_text 'Inst preferenceloader [2.2.8] (2.2.6-1' "$work/out" \
    "without a version, a reinstall goes back to the pinned 2.2.6-1 (why Codling names the version)"
simulate upgraded +hello-tweak
expect_text 'Inst hello-tweak (1.0' "$work/out" "another package installs"
expect_no_text 'preferenceloader' "$work/out" "installing another package leaves 2.2.8 as it is"

# 4. Versions the helper refuses.
for operation in +preferenceloader= +preferenceloader=../2 '+preferenceloader=2.2.8 x' +=2.2.8 \
    =preferenceloader= '=preferenceloader=-1' '+preferenceloader=2.2.8=1'; do
    simulate fresh "$operation"
    expect_status "$status" 64 "the helper refuses $operation"
    expect_no_text 'Inst ' "$work/out" "apt does not run for $operation"
done

echo "$((checks - failures)) of $checks checks passed"
[ "$failures" -eq 0 ]
