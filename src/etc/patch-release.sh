#!/bin/bash

# Keep partial paginated responses away from jq. All diagnostics go to stderr,
# since callers use stdout for JSON. gh uses GH_TOKEN/GITHUB_TOKEN in Actions.
github_api_json() {
    local endpoint=$1 shape=$2 attempt response rc
    local -a args=(api "$endpoint")
    [[ "$shape" != pages ]] || args+=(--paginate --slurp)
    for attempt in 1 2 3; do
        if response=$(gh "${args[@]}"); then
            if [[ "$shape" == pages ]]; then
                if jq -ce 'if type == "array" and all(.[]; type == "array") then add // [] else error("Expected release pages") end' <<< "$response"; then
                    return 0
                fi
            elif jq -ce 'if type == "object" then . else error("Expected release object") end' <<< "$response"; then
                return 0
            fi
            rc=invalid-json
        else
            rc=$?
        fi
        printf 'GitHub API %s: attempt %s/3 failed (%s)\n' "$endpoint" "$attempt" "$rc" >&2
        [[ "$attempt" == 3 ]] || sleep "$((attempt * 5))"
    done
    return 1
}

# Resolve one published patch release for both the build and scheduled check.
patch_release() (
    set -o pipefail
    case "$1" in
        https://codeberg.org/*)
            [[ "$2" == stable ]] || return 1
            local repo=${1#https://codeberg.org/}
            curl -fsSL --retry 3 --max-time 60 "https://codeberg.org/api/v1/repos/$repo/releases/latest" |
                jq -e 'select(.draft == false and .prerelease == false and .published_at != null)
                    | .assets |= map(select(.name | endswith(".mpp"))
                        | select((.browser_download_url // "") | startswith("https://")))'
            ;;
        *)
            local releases
            releases=$(github_api_json "repos/$1/releases?per_page=100" pages) || return 1
            select_patch_release "$2" <<< "$releases"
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
