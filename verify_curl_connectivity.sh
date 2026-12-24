#!/usr/bin/env bash
set -euo pipefail

for url in "$@"; do
  timeout 30s bash -c 'until ./curl_request_api.sh "$1"; do sleep 5; done' _ "$url"
done
