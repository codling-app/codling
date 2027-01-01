#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Prints the package version of a build.
#
#   scripts/package-version.sh [BASE]
#
# A tag build: v0.1.0 gives 0.1.0, and v0.1.0-rc.1 gives 0.1.0~rc.1 (Git
# does not allow ~ in a tag's name). BASE, when given, must match the tag.
#
# Any other build leads up to the next release candidate. After
# v0.1.0-rc.12 the builds are 0.1.0~rc.13~beta.1, 0.1.0~rc.13~beta.2 and
# so on, counting this workflow's hand-started builds that succeeded since
# rc.12 was published. Each one sorts after rc.12 and after every earlier
# build, so it installs as an update and never as a downgrade, and before
# rc.13 itself. Without BASE, the release of the newest release candidate
# is used (0.0.0 when there is none).
#
# Environment: REF_TYPE and REF_NAME (github.ref_type and github.ref_name),
# RUN_NUMBER (github.run_number), WORKFLOW (this workflow's file name), and
# GH_REPO and GH_TOKEN for gh.
set -eu

base=${1:-}

if [ "$REF_TYPE" = tag ]; then
    tag=${REF_NAME#v}
    release=${tag%%-*}
    if [ "$release" != "$tag" ]; then
        version="$release~${tag#*-}"
    else
        version=$tag
    fi
    if [ -n "$base" ] && [ "$release" != "$base" ]; then
        echo "Tag $REF_NAME does not match the version $base" >&2
        exit 1
    fi
    echo "$version"
    exit 0
fi

tags=$(gh api "repos/$GH_REPO/tags?per_page=100" --jq '.[].name')
if [ -z "$base" ]; then
    base=$(printf '%s\n' "$tags" | sed -n 's/^v\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)-rc\.[0-9][0-9]*$/\1/p' |
        sort -u -t. -k1,1n -k2,2n -k3,3n | tail -n 1)
    base=${base:-0.0.0}
fi
last=$(printf '%s\n' "$tags" | sed -n "s/^v$base-rc\\.\\([0-9][0-9]*\\)\$/\\1/p" | sort -n | tail -n 1)

since=1970-01-01T00:00:00Z
if [ -n "$last" ]; then
    # When the release was published; a tag with no release counts from
    # its commit.
    since=$(gh api "repos/$GH_REPO/releases/tags/v$base-rc.$last" --jq '.published_at // empty' 2>/dev/null || true)
    if [ -z "$since" ]; then
        since=$(gh api "repos/$GH_REPO/commits/v$base-rc.$last" --jq .commit.committer.date)
    fi
fi

earlier=$(gh api -X GET "repos/$GH_REPO/actions/workflows/$WORKFLOW/runs" -f event=workflow_dispatch \
    -f status=success -f "created=>=$since" -F per_page=100 \
    --jq "[.workflow_runs[] | select(.run_number < $RUN_NUMBER)] | length")

echo "$base~rc.$((${last:-0} + 1))~beta.$((earlier + 1))"
