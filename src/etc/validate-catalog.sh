#!/bin/bash
# Offline checks for catalog changes; no external releases or APKs are downloaded.
set -euo pipefail
catalog=src/etc/providers.json
jq -e 'type == "array" and length > 0 and all(.[];
    (.choice | type == "string" and length > 0) and
    (.label | type == "string" and length > 0) and
    (.script | test("^[A-Za-z0-9_-]+\\.sh$")) and
    (.targets | type == "object" and length > 0 and all(.[]; type == "string" and length > 0)) and
    ((.setup // "") as $setup | ["", "experimental", "piko", "rushiranpise"] | index($setup) != null) and
    (.check == null or (
        ((.check.repo | test("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")) or
         (.check.mode == "patch-stable" and
          (.check.repo | test("^https://(codeberg[.]org|git[.]kvkdns[.]org)/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")))) and
        (.check.mode as $mode | ["latest", "patch-stable", "patch-beta"] | index($mode) != null) and
        (.check.assets | type == "array" and length > 0 and all(.[]; test("^[A-Za-z0-9_.-]+\\.apk$")))
    )))' "$catalog"

# The workflow_dispatch choice list is static in GitHub Actions. Check it against
# the catalog rather than letting the two silently drift apart.
choices=$(jq -r '.[].choice' "$catalog" | sort)
dropdown=$(sed -n "s/^          - '\([^']*\)'$/\1/p" .github/workflows/manual-patch.yml | sort)
if [[ "$choices" != "$dropdown" ]]; then
    echo 'Manual workflow choices must match providers.json' >&2
    diff -u <(printf '%s\n' "$choices") <(printf '%s\n' "$dropdown") || true
    exit 1
fi
while IFS= read -r script; do
    if [[ ! -f "src/build/$script" ]]; then
        echo "Missing build script: $script" >&2
        exit 1
    fi
done < <(jq -r '.[].script' "$catalog" | sort -u)

output=$(mktemp)
trap 'rm -f "$output"' EXIT
PATCH_ORG='' PATCH_ORGS=$(jq -c 'map(.choice)' "$catalog") GITHUB_OUTPUT="$output" sh src/etc/patch-matrix.sh
matrix=$(sed -n 's/^matrix=//p' "$output")
jq -e '(.include | length) > 0 and (.include | length) <= 254 and all(.include[]; (.targets | length) >= 1 and (.targets | length) <= 3)' <<< "$matrix"
echo "Full catalog: $(jq '.include | length' <<< "$matrix") of 254 available patch jobs"
