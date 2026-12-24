#!/usr/bin/env bash
set -euxo pipefail

# install dependencies
./install_deps.sh

# install zerobrew
curl -fsSL https://zerobrew.rs/install | bash
zb install sqldiff sqlite uv
# pick up zb bin folder
export PATH="$HOME/.zerobrew/bin:$HOME/.local/share/zerobrew/prefix/bin:$PATH"

# Check for required commands
command -v uv > /dev/null
command -v sqldiff > /dev/null
command -v sqlite3 > /dev/null

# install curl-impersonate
./install_curl.sh

# populate CF cookies (EGOV)
./populate_cookies.sh "https://egov.uscis.gov/processing-times/"

# cache Next.js action ids once for the whole build
cache_next_action_id() {
    local action_name="$1"
    local cache_var="NEXT_ACTION_ID_$(printf '%s' "$action_name" | tr '[:lower:]' '[:upper:]' | tr -cd 'A-Z0-9')"
    local action_id

    action_id="$(./resolve_next_action_id.py "$action_name")"
    printf -v "$cache_var" '%s' "$action_id"
    export "$cache_var"
}

cache_next_action_id getFormNumbers
cache_next_action_id getFormCategories
cache_next_action_id getOfficesScs
cache_next_action_id getProcessingTime

# Initialize the versioned schema before loading any data.
python3 database_schema.py uscis.db

# forms
./populate_forms.sh

# formtypes
./populate_form_types.sh

# formoffices
./populate_form_types_offices.sh

# processing times
./populate_processing_times.sh

# populate CF cookies (FIRST)
./populate_cookies.sh "https://first.uscis.gov/"

# FOIA
./populate_foia_processing_times.sh

# must be last for selftest checksums
./populate_metadata.sh

# rename to current date
dbname="$(date +%F)"
mv uscis.db "$dbname.db"

# generate raw sqldiff
sqldiff prev/*.db "$dbname.db" > sqldiff.txt

# generate changelog
sqldiff=$(<sqldiff.txt)
max_diff_length=124000
if [ "$(wc -c < sqldiff.txt)" -gt "$max_diff_length" ]
then
    printf -v sqldiff '%.*s...\n\nTruncated for length' $max_diff_length "$(<sqldiff.txt)"
fi

printf "$(<changelog-template.txt)" "$(basename prev/*.db .db)" "$dbname" "$sqldiff" > changelog.txt

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    printf 'dbname=%s\n' "$dbname" >> "$GITHUB_OUTPUT"
fi
