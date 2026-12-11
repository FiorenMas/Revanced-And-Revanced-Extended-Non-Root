#!/bin/bash

# Resolve one published patch release for both the build and scheduled check.
patch_release() (
    set -o pipefail
    case "$1" in
        https://codeberg.org/*|https://git.kvkdns.org/*)
            [[ "$2" == stable ]] || return 1
            local host=${1#https://}
            host=${host%%/*}
            local repo=${1#https://$host/}
            curl -fsSL --retry 3 --max-time 60 "https://$host/api/v1/repos/$repo/releases/latest" |
                jq -e 'select(.draft == false and .prerelease == false and .published_at != null)
                    | .assets |= map(select(.name | endswith(".mpp"))
                        | select((.browser_download_url // "") | startswith("https://")))'
            ;;
        *)
            gh api --paginate "repos/$1/releases?per_page=100" | jq -cs 'add // []' | select_patch_release "$2"
            ;;
    esac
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
