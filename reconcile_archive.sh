#!/usr/bin/env bash
set -euo pipefail

: "${GH_REPO:?Set GH_REPO}" "${ARCHIVE_URL:?Set ARCHIVE_URL}" "${ARCHIVE_API_TOKEN:?Set ARCHIVE_API_TOKEN}"
archive=${ARCHIVE_URL%/}
end=$(date -u +%F)
start=$(date -u -d "$end 13 days ago" +%F)
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT

archive_request() {
  local status
  status=$(curl --silent --show-error --fail --proto '=https' --connect-timeout 15 --max-time 180 \
    --header "Authorization: Bearer $ARCHIVE_API_TOKEN" --write-out '%{http_code}' "$@") || return 1
  [[ "$status" == 2[0-9][0-9] ]] || { echo "Archive API returned HTTP $status" >&2; return 1; }
}

archive_request --output "$workdir/gaps.json" "$archive/gaps?from=$start&to=$end"
gaps=$(jq -r --arg start "$start" --arg end "$end" '
  .gaps | if type == "array" and all(.[]; type == "string" and
    test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$") and . >= $start and . <= $end)
  then unique[] else error("Invalid archive gaps response") end' "$workdir/gaps.json")
[[ -n "$gaps" ]] || exit 0

published=$(gh api --paginate --slurp "repos/$GH_REPO/releases?per_page=100" |
  jq -r --arg start "$start" --arg end "$end" '.[][] |
    select(.draft == false and .prerelease == false and .published_at != null and
      .tag_name >= $start and .tag_name <= $end) | .tag_name')

failed=0
while IFS= read -r day; do
  grep -Fxq -- "$day" <<< "$published" || continue
  snapshot="$workdir/$day.db"
  if gh release download "$day" --pattern "$day.db" --output "$snapshot" &&
    archive_request --output /dev/null --header 'Content-Type: application/octet-stream' \
      --data-binary "@$snapshot" "$archive/db?date=$day"; then
    echo "Recovered $day."
  else
    echo "Failed to reconcile $day" >&2
    failed=1
  fi
done <<< "$gaps"
exit "$failed"
