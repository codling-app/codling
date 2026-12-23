#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Checks, with a real apt, that what apt says about a refused change reaches
# Codling (apt_quiet in Helper/codling-helper.c):
#
#   1. when an installed package has unmet dependencies, as after a package
#      manager installs one with dpkg -i, simulate and apply both report
#      which package it is and what it needs, not only apt's last line
#      ("Unmet dependencies. Try 'apt --fix-broken install'...");
#   2. a change apt can make still comes with its Remv lines, which Codling
#      reads to show the review.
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

cc -std=gnu11 -Wall -Wextra -Werror -Wno-format-truncation -I"$here/Helper" -o "$work/driver" \
    "$here/Helper/tests/apt_output_driver.c" "$here/Helper/repack.c" "$here/Helper/sha256.c"

# The jailbreak root the helper finds itself in, with the system's apt-get.
root="$work/root"
mkdir -p "$root/Applications/Codling.app" "$root/usr/bin"
touch "$root/Applications/Codling.app/codling-helper"
ln -s "$(command -v apt-get)" "$root/usr/bin/apt-get"

# An apt state with the given dpkg status, and no sources.
make_state() {
    state="$work/$1"
    mkdir -p "$state/etc/apt/apt.conf.d" "$state/etc/apt/preferences.d" "$state/etc/apt/sources.list.d" \
        "$state/var/lib/apt/lists/partial" "$state/var/cache/apt/archives/partial" "$state/var/lib/dpkg"
    cat > "$state/var/lib/dpkg/status"
    cat > "$work/$1.conf" <<CONF
Dir "$state/";
Dir::State::status "$state/var/lib/dpkg/status";
Debug::NoLocking "true";
APT::Sandbox::User "$(id -un)";
CONF
}

# 1. An installed package depends on one that is not there.
make_state broken <<'STATUS'
Package: needs-something
Status: install ok installed
Version: 1.0
Architecture: all
Depends: missing-thing
Description: Installed with dpkg -i, without what it depends on.

Package: other-package
Status: install ok installed
Version: 1.0
Architecture: all
Description: A package that is fine.

STATUS
"$work/driver" "$root" "$work/broken.conf" simulate -other-package > "$work/simulate.json" || true
expect_text '"status":100' "$work/simulate.json" "simulate fails while a package has unmet dependencies"
expect_text 'needs-something : Depends: missing-thing' "$work/simulate.json" \
    "simulate names the package with unmet dependencies and what it needs"
"$work/driver" "$root" "$work/broken.conf" apply --allow-removals -other-package > "$work/apply.json" || true
expect_text 'needs-something : Depends: missing-thing' "$work/apply.json" \
    "apply names the package with unmet dependencies and what it needs"

# 2. Nothing is broken: the removal is planned.
make_state healthy <<'STATUS'
Package: other-package
Status: install ok installed
Version: 1.0
Architecture: all
Description: A package that is fine.

STATUS
"$work/driver" "$root" "$work/healthy.conf" simulate -other-package > "$work/plan.json"
expect_text '"status":0' "$work/plan.json" "a change apt can make is simulated"
expect_text 'Remv other-package [1.0]' "$work/plan.json" "the simulation still has its Remv lines"

echo "$((checks - failures)) of $checks checks passed"
[ "$failures" -eq 0 ]
