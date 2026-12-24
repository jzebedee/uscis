#!/usr/bin/env bash
set -euo pipefail

tag=${1:?Usage: publish_daily_release.sh YYYY-MM-DD SNAPSHOT CHANGELOG}
snapshot=${2:?Expected snapshot path}
changelog=${3:?Expected changelog path}
[[ "$tag" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ && ${snapshot##*/} == "$tag.db" && -s "$snapshot" ]]
releases="repos/${GH_REPO:?Set GH_REPO}/releases"
release=$(gh api --paginate --slurp "$releases?per_page=100" |
  jq -ce --arg tag "$tag" '[.[][] | select(.tag_name == $tag)] |
    if length <= 1 then .[0] // {} else error("Multiple daily releases") end')
if [[ "$release" == '{}' ]]; then
  release=$(gh api --method POST "$releases" -f tag_name="$tag" -f target_commitish="${GITHUB_SHA:?Set GITHUB_SHA}" \
    -f name="$tag" -F "body=@$changelog" -F draft=true)
fi

id=$(jq -er '.id' <<< "$release")
draft=$(jq -r '.draft' <<< "$release")
daily_asset() {
  gh api --paginate --slurp "$releases/$id/assets?per_page=100" |
    jq -ce --arg name "$tag.db" '[.[][] | select(.name == $name)]'
}

assets=$(daily_asset)
if [[ "$draft" == true && "$assets" == '[]' ]]; then
  gh release upload "$tag" "$snapshot"
  assets=$(daily_asset)
fi
if ! jq -e 'length == 1 and .[0].state == "uploaded" and .[0].size > 0' <<< "$assets" >/dev/null; then
  echo "Release $tag is missing its uploaded $tag.db asset" >&2
  exit 1
fi
if [[ "$draft" == true ]]; then
  gh api --method PATCH "$releases/$id" -F draft=false --silent
fi
