#!/bin/bash

# Select the same published release from either a fetched response or the API.
patch_release_from_json() {
    jq -e --arg channel "$2" '
        map(select(.draft == false and .published_at != null)
            | select($channel == "beta" or .prerelease == false))
        | sort_by(.published_at, (.prerelease | not), .id) | last
        | select(. != null)
    ' <<< "$1"
}

patch_release() (
    set -o pipefail
    releases=$(gh api --paginate "repos/$1/releases?per_page=100" | jq -s 'add // []') || exit 1
    patch_release_from_json "$releases" "$2"
)

# Only the patch formats consumed by utils.sh; stable keeps the dev-asset exclusion.
patch_assets() {
    jq -c --arg channel "$1" '[.assets[]
        | select(.name | test("\\.(mpp|reseam)$"))
        | select($channel == "beta" or (.name | contains("dev") | not))]'
}
