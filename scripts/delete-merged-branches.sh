#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
#
# Lists, and with DELETE=true deletes, the branches whose work is done: a
# branch whose head is part of the default branch, or whose pull request
# was merged or closed. GitHub's Restore branch button brings back a
# branch deleted after its pull request. A branch with an open pull
# request, or with commits that are in no pull request and not in the
# default branch, is kept and listed.
#
# Needs: gh with a token that may delete branches, a full clone of the
# repository (fetch-depth: 0), and GITHUB_REPOSITORY.

set -euo pipefail

repo=${GITHUB_REPOSITORY:?set GITHUB_REPOSITORY to owner/name}
delete=${DELETE:-false}
default=$(gh api "repos/$repo" --jq .default_branch)
# Pull requests from forks name branches of other repositories; match by
# id, which stays when a repository is renamed or moved.
repo_id=$(gh api "repos/$repo" --jq .id)

git fetch --quiet --prune origin '+refs/heads/*:refs/remotes/origin/*'

pulls=$(mktemp)
trap 'rm -f "$pulls"' EXIT
gh api --paginate "repos/$repo/pulls?state=all&per_page=100" \
  --jq ".[] | select(.head.repo.id == $repo_id) | [.head.ref, .state, (if .merged_at then \"merged\" else \"\" end), .number] | @tsv" \
  > "$pulls"

done_count=0
kept_count=0
while IFS= read -r branch; do
  [ "$branch" = "$default" ] && continue
  head=$(git rev-parse --verify --quiet "refs/remotes/origin/$branch" || true)
  states=$(awk -F'\t' -v b="$branch" '$1 == b { print $2 $3 "#" $4 }' "$pulls" | paste -sd ' ' -)
  reason=""
  if [[ " $states " == *" open#"* ]]; then
    reason=""
  elif [ -n "$head" ] && git merge-base --is-ancestor "$head" "refs/remotes/origin/$default"; then
    reason="part of $default"
  elif [[ "$states" == *"closedmerged#"* ]]; then
    reason="pull request merged"
  elif [[ "$states" == *"closed#"* ]]; then
    reason="pull request closed"
  fi
  if [ -z "$reason" ]; then
    kept_count=$((kept_count + 1))
    echo "keep    $branch${states:+ ($states)}"
    continue
  fi
  done_count=$((done_count + 1))
  if [ "$delete" = true ]; then
    gh api --silent -X DELETE "repos/$repo/git/refs/heads/$branch"
    echo "deleted $branch ($reason)"
  else
    echo "done    $branch ($reason)"
  fi
done < <(gh api --paginate "repos/$repo/branches?per_page=100" --jq '.[].name')

if [ "$delete" = true ]; then
  echo "Deleted $done_count branches; kept $kept_count."
else
  echo "$done_count branches are done and would be deleted; $kept_count are kept. Run again with delete to delete them."
fi
