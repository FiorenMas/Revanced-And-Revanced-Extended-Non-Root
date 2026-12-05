#!/bin/bash

# Resolve one published patch release for both the build and scheduled check.
patch_release() (
    set -o pipefail
    gh api --paginate "repos/$1/releases?per_page=100" | jq -cs 'add // []' | select_patch_release "$2"
)

# Also used by the scheduled checker with its cached release list.
select_patch_release() {
    jq -e --arg channel "$1" '
        map(select(.draft == false and .published_at != null)
            | select($channel == "beta" or .prerelease == false))
        | sort_by(.published_at, (.prerelease | not), .id) | last
        | select(. != null)
    '
}

# Only the patch formats consumed by utils.sh; stable keeps the dev-asset exclusion.
patch_assets() {
    jq -c --arg channel "$1" '[.assets[]
        | select(.name | test("\\.(mpp|reseam)$"))
        | select($channel == "beta" or (.name | contains("dev") | not))]'
}
