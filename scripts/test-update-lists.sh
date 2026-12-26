#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Checks, with a real apt, that `codling-helper update-lists URI...` has apt
# read only the sources at those addresses (update_lists_only in
# Helper/codling-helper.c), so that a refresh that found one source changed
# does not wait for apt to read every source:
#
#   1. without addresses, apt reads every source, as before;
#   2. with one address, apt reads that source again, from a one-line
#      sources.list or from a stanza of a deb822 .sources file, with or
#      without a trailing "/", and keeps every other source's lists as they
#      were, although it did not read them;
#   3. with two addresses, it reads both;
#   4. an address no source names reads nothing and changes nothing, and
#      answers status 0;
#   5. an address that is not http or https, or holds a space or a quote, is
#      refused before apt runs;
#   6. apt checks the signatures of what it reads as always: a source whose
#      Release file no longer matches its index is not taken;
#   7. the copy of apt's sources files is gone afterwards, and apt, with its
#      own sources files, knows every source's packages.
#
# Repositories are served on 127.0.0.1. Needs apt, python3 and a C
# compiler, as on Ubuntu. Runs without root.

set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
server=
cleanup() {
    [ -n "$server" ] && kill "$server" 2>/dev/null || true
    rm -rf "$work"
}
trap cleanup EXIT

failures=0
checks=0
expect() {
    checks=$((checks + 1))
    if [ "$1" != "$2" ]; then
        failures=$((failures + 1))
        echo "not ok: $3 (expected $2, got $1)" >&2
        [ -f "$work/out" ] && sed 's/^/  /' "$work/out" >&2
    fi
}

cc -std=gnu11 -Wall -Wextra -Werror -Wno-format-truncation -I"$here/Helper" -o "$work/driver" \
    "$here/Helper/tests/update_lists_driver.c" "$here/Helper/repack.c" "$here/Helper/sha256.c"

# Three flat repositories, each with one package at a version, and a Release
# file that lists its index. Each publication is dated a little later than
# the one before, so that the server does not answer apt that it has not
# changed since.
stamp=$(($(date +%s) - 3600))
publish() {
    stamp=$((stamp + 10))
    mkdir -p "$work/srv/$1"
    printf 'Package: %s-tweak\nVersion: %s\nArchitecture: all\nFilename: ./%s.deb\nSize: 1\nDescription: Test.\n' \
        "$1" "$2" "$1" > "$work/srv/$1/Packages"
    python3 -I - "$work/srv/$1" <<'PY'
import hashlib, os, sys
directory = sys.argv[1]
packages = open(os.path.join(directory, "Packages"), "rb").read()
open(os.path.join(directory, "Release"), "w").write(
    "Origin: Test\nLabel: Test\nSuite: stable\nCodename: test\nArchitectures: all\n"
    "Date: Fri, 25 Dec 2026 00:00:00 UTC\nSHA256:\n %s %d Packages\n"
    % (hashlib.sha256(packages).hexdigest(), len(packages)))
PY
    touch -d "@$stamp" "$work/srv/$1/Packages" "$work/srv/$1/Release"
}
publish chariz 1.0
publish havoc 1.0
publish nexus 1.0

port=$(python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
python3 -I -m http.server "$port" --bind 127.0.0.1 --directory "$work/srv" > "$work/http.log" 2>&1 &
server=$!
base="http://127.0.0.1:$port"

# The jailbreak root the helper finds itself in, which is apt's root too:
# one source in sources.list, two in a deb822 file.
root="$work/root"
lists="$root/var/lib/apt/lists"
mkdir -p "$root/Applications/Codling.app" "$root/usr/bin" "$root/etc/apt/apt.conf.d" "$root/etc/apt/preferences.d" \
    "$root/etc/apt/sources.list.d" "$root/etc/apt/trusted.gpg.d" "$lists/partial" \
    "$root/var/cache/apt/archives/partial" "$root/var/lib/dpkg"
touch "$root/Applications/Codling.app/codling-helper" "$root/var/lib/dpkg/status"
ln -s "$(command -v apt-get)" "$root/usr/bin/apt-get"
printf '# Chariz\ndeb [trusted=yes] %s/chariz/ ./\n' "$base" > "$root/etc/apt/sources.list"
cat > "$root/etc/apt/sources.list.d/codling.sources" <<SOURCES
Types: deb
URIs: $base/havoc/
Suites: ./
Trusted: yes

Types: deb
URIs: $base/nexus/
Suites: ./
Trusted: yes
SOURCES
cat > "$work/apt.conf" <<CONF
Dir "$root/";
Dir::State::status "$root/var/lib/dpkg/status";
Debug::NoLocking "true";
APT::Sandbox::User "$(id -un)";
Acquire::Languages "none";
CONF

for _ in 1 2 3 4 5 6 7 8 9 10; do
    if python3 -I -c "import urllib.request; urllib.request.urlopen('$base/chariz/Release')" 2> /dev/null; then
        break
    fi
    sleep 0.5
done

update() {
    status=0
    "$work/driver" "$root" "$work/apt.conf" "$@" > "$work/out" 2>&1 || status=$?
}
# The version of NAME-tweak in apt's lists, or "none".
listed() {
    file=$(ls "$lists" | grep "_${1}_" | grep '_Packages$' || true)
    if [ -z "$file" ]; then
        echo none
        return
    fi
    sed -n 's/^Version: //p' "$lists/$file"
}
# The version of NAME-tweak apt would install, with its own sources files.
candidate() {
    APT_CONFIG="$work/apt.conf" apt-cache policy "$1-tweak" 2> /dev/null | sed -n 's/^ *Candidate: //p'
}
said() {
    if grep -qF -- "$1" "$work/out"; then echo yes; else echo no; fi
}
# The sources apt read, as apt names them, without the trailing "/".
read_sources() {
    python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["output"])' "$work/out" |
        sed -n 's/^\(Get\|Hit\|Ign\|Err\):[0-9]* \([^ ]*\) .*/\2/p' | sort -u | tr '\n' ' '
}

# 1. Every source.
update
expect "$status" 0 "update-lists runs"
expect "$(said '"status":0')" yes "apt-get update succeeds"
expect "$(listed chariz) $(listed havoc) $(listed nexus)" "1.0 1.0 1.0" "apt reads every source"

# 2. One source, from sources.list; the others' lists stay.
publish chariz 1.1
publish havoc 1.1
publish nexus 1.1
update "$base/chariz/"
expect "$status" 0 "update-lists with one address runs"
expect "$(said '"status":0')" yes "apt-get update of one source succeeds"
expect "$(read_sources)" "$base/chariz " "apt reads only Chariz"
expect "$(listed chariz) $(listed havoc) $(listed nexus)" "1.1 1.0 1.0" \
    "apt has Chariz's new version and keeps the others' lists"
expect "$(candidate chariz) $(candidate havoc) $(candidate nexus)" "1.1 1.0 1.0" \
    "apt knows every source's packages afterwards"

# One stanza of the deb822 file, named without the trailing "/".
update "$base/nexus"
expect "$status" 0 "update-lists with a deb822 source runs"
expect "$(read_sources)" "$base/nexus " "apt reads only Nexus"
expect "$(listed chariz) $(listed havoc) $(listed nexus)" "1.1 1.0 1.1" "apt has Nexus's new version"

# 3. Two sources, one from each file.
publish chariz 1.2
publish havoc 1.2
update "$base/havoc/" "$base/chariz/"
expect "$status" 0 "update-lists with two addresses runs"
expect "$(read_sources)" "$base/chariz $base/havoc " "apt reads Chariz and Havoc"
expect "$(listed chariz) $(listed havoc) $(listed nexus)" "1.2 1.2 1.1" "apt has both new versions"

# 4. An address no source names.
publish nexus 1.3
update "https://repo.example.com/"
expect "$status" 0 "update-lists with an unknown address runs"
expect "$(said '"status":0')" yes "it answers status 0"
expect "$(said 'apt reads no source at these addresses')" yes "it says apt read nothing"
expect "$(listed chariz) $(listed havoc) $(listed nexus)" "1.2 1.2 1.1" "no list changes"

# 5. Addresses the helper refuses.
for address in "file:$work/srv/nexus/" "$base/nexus/ x" "$base/ne\"xus/" "ftp://127.0.0.1/" ""; do
    update "$address"
    expect "$status" 64 "the helper refuses '$address'"
    expect "$(said 'Get:')" no "apt does not run for '$address'"
done
expect "$(listed nexus)" 1.1 "nothing was read"

# 6. A new Release file, and an index that does not match it.
publish nexus 1.4
printf 'Package: nexus-tweak\nVersion: 9.9\nArchitecture: all\nFilename: ./nexus.deb\nSize: 1\nDescription: Test.\n' \
    > "$work/srv/nexus/Packages"
update "$base/nexus/"
expect "$status" 0 "update-lists with a mismatched index runs"
expect "$(said 'Hash Sum mismatch')" yes "apt checks the index against the Release file"
expect "$(listed nexus)" 1.1 "apt does not take an index that does not match its Release file"

# 7. The copy is gone.
expect "$(ls "$root/var/lib/apt" | grep -c codling-sources || true)" 0 "the copy of the sources files is removed"
expect "$(candidate chariz) $(candidate havoc) $(candidate nexus)" "1.2 1.2 1.1" \
    "apt knows every source's packages at the end"

echo "$checks checks, $failures failed"
[ "$failures" -eq 0 ]
