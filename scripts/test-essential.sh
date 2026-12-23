#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Checks, with a real apt, that Codling's package keeps a Procursus bootstrap
# whole (the Depends and Provides lines in scripts/package-deb.sh).
#
# Procursus's essential package cannot be removed. It depends on one of
# Sileo, Zebra, Installer, cydia or openssh-server, so that a device always
# keeps a way to manage its packages. This test checks that:
#
#   1. when Dopamine installs Codling as the only package manager, nothing is
#      broken, and apt can make a change;
#   2. with Codling installed, Sileo can be removed without touching essential;
#   3. a package that needs a version of Cydia itself is still not satisfied
#      by Codling;
#   4. without Codling's Provides line, the first case is broken. This is what
#      a first jailbreak on an iPhone 11 Pro Max with iOS 26.0 showed, so the
#      test can find the problem.
#
# Needs apt. Runs without root.

set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

failures=0
checks=0
expect_status() {
    checks=$((checks + 1))
    if [ "$1" != "$2" ]; then
        failures=$((failures + 1))
        echo "not ok: $3 (expected status $2, got $1)" >&2
        sed 's/^/  /' "$work/out" >&2
    fi
}
expect_text() {
    checks=$((checks + 1))
    if ! grep -qF -- "$1" "$work/out"; then
        failures=$((failures + 1))
        echo "not ok: $2" >&2
        sed 's/^/  /' "$work/out" >&2
    fi
}

# Codling's own lines, as scripts/package-deb.sh writes them.
depends=$(sed -n 's/^Depends: //p' "$here/scripts/package-deb.sh")
provides=$(sed -n 's/^Provides: //p' "$here/scripts/package-deb.sh")
[ -n "$depends" ] && [ -n "$provides" ] || { echo "not ok: no Depends or Provides in package-deb.sh" >&2; exit 1; }

# The dependency line of Procursus's essential package
# (build_info/essential.control).
essential='org.coolstar.sileo (>= 2.1) | xyz.willy.zebra (>= 1.1.19) | me.apptapp.installer (>= 5.1) | cydia | openssh-server'

# state NAME PROVIDES [EXTRA_STATUS]: an apt state with essential, what
# Codling depends on, Codling with PROVIDES, and EXTRA_STATUS; and a source
# with one more package to install.
state() {
    root="$work/$1"
    mkdir -p "$root/etc/apt/apt.conf.d" "$root/etc/apt/preferences.d" "$root/etc/apt/sources.list.d" \
        "$root/var/lib/apt/lists/partial" "$root/var/cache/apt/archives/partial" "$root/var/lib/dpkg" "$root/repo"
    {
        printf 'Package: essential\nEssential: yes\nPriority: required\nStatus: install ok installed\n'
        printf 'Version: 0-5\nArchitecture: all\nDepends: %s\nDescription: Test.\n\n' "$essential"
        printf 'Package: firmware\nStatus: install ok installed\nVersion: 26.0\nArchitecture: all\nDescription: Test.\n\n'
        printf 'Package: uikittools\nStatus: install ok installed\nVersion: 2.1.6\nArchitecture: all\nDescription: Test.\n\n'
        printf 'Package: com.nexusjb.codling\nStatus: install ok installed\nVersion: 0.1.0\nArchitecture: all\n'
        printf 'Depends: %s\n' "$depends"
        if [ -n "$2" ]; then
            printf 'Provides: %s\n' "$2"
        fi
        printf 'Description: Test.\n\n'
        printf '%s' "${3:-}"
    } > "$root/var/lib/dpkg/status"
    printf 'Package: hello-tweak\nVersion: 1.0\nArchitecture: all\nFilename: ./hello.deb\nSize: 1\nDescription: Test.\n\n' \
        > "$root/repo/Packages"
    printf 'Package: needs-cydia-itself\nVersion: 1.0\nArchitecture: all\nDepends: cydia (>= 1.1.32)\n' \
        >> "$root/repo/Packages"
    printf 'Filename: ./old.deb\nSize: 1\nDescription: Test.\n\n' >> "$root/repo/Packages"
    printf 'deb [trusted=yes] file:%s/repo ./\n' "$root" > "$root/etc/apt/sources.list"
    cat > "$work/$1.conf" <<CONF
Dir "$root/";
Dir::State::status "$root/var/lib/dpkg/status";
Debug::NoLocking "true";
APT::Sandbox::User "$(id -un)";
Acquire::Languages "none";
CONF
    APT_CONFIG="$work/$1.conf" apt-get update -q=1 > "$work/out" 2>&1
}

# apt NAME ARGUMENTS...: runs apt-get with the state NAME, into $work/out.
apt() {
    name=$1
    shift
    status=0
    APT_CONFIG="$work/$name.conf" apt-get -q=1 "$@" > "$work/out" 2>&1 || status=$?
}

sileo='Package: org.coolstar.sileo
Status: install ok installed
Version: 2.5.1
Architecture: all
Description: Test.

'

# 1. Codling alone.
state alone "$provides"
apt alone check
expect_status "$status" 0 "nothing is broken with Codling as the only package manager"
apt alone install -s hello-tweak
expect_status "$status" 0 "apt can install a package with Codling as the only package manager"
expect_text 'Inst hello-tweak (1.0' "the installation is planned"

# 2. Sileo can go.
state both "$provides" "$sileo"
apt both remove -s org.coolstar.sileo
expect_status "$status" 0 "Sileo can be removed while Codling is installed"
expect_text 'Remv org.coolstar.sileo [2.5.1]' "only Sileo is removed"

# 3. A version of Cydia itself is not provided.
apt alone install -s needs-cydia-itself
expect_status "$status" 100 "a package that needs a version of Cydia itself does not install"

# 4. Without the Provides line, as on the device.
state without ""
apt without check
expect_status "$status" 100 "without Provides, essential's dependency is unmet"
expect_text 'essential : Depends: org.coolstar.sileo (>= 2.1)' "apt names essential's dependency"

echo "$((checks - failures)) of $checks checks passed"
[ "$failures" -eq 0 ]
