#!/bin/bash
# Check all scheduled providers, reusing authenticated, paginated API responses.
set -euo pipefail
source src/etc/patch-release.sh
source src/etc/6zev-compatibility.sh

api_pages() {
    gh api --paginate "$1" | jq -cs 'add // []'
}

# Fetch the shared output release and all its APK timestamps only once.
output_releases=$(api_pages "repos/$repository/releases?per_page=100")
release_id=$(jq -r '[.[] | select(.tag_name == "all" and .draft == false) | .id] | first // empty' <<< "$output_releases")
output_assets='[]'
if [[ -n "$release_id" ]]; then
    output_assets=$(api_pages "repos/$repository/releases/$release_id/assets?per_page=100")
fi

declare -A releases_by_repo
selected=()
providers=$(jq -c '.[] | select(.check != null)' src/etc/providers.json)
while IFS= read -r provider; do
    [[ -n "$provider" ]] || continue
    choice=$(jq -r '.choice' <<< "$provider")
    repo=$(jq -r '.check.repo' <<< "$provider")
    mode=$(jq -r '.check.mode' <<< "$provider")
    echo "::group::Check $choice ($repo, $mode)"

    if [[ ! ${releases_by_repo[$repo]+cached} ]]; then
        if ! releases_by_repo[$repo]=$(api_pages "repos/$repo/releases?per_page=100"); then
            releases_by_repo[$repo]='[]'
            echo "::warning::Cannot retrieve releases for $repo; skipping its scheduled checks"
        fi
    fi
    releases=${releases_by_repo[$repo]}
    case "$mode" in
        patch-stable|patch-beta)
            channel=${mode#patch-}
            if release=$(select_patch_release "$channel" <<< "$releases"); then
                assets=$(patch_assets "$channel" <<< "$release")
                date1=$(jq -r '[.[].updated_at | select(. != null)] | max // empty' <<< "$assets")
                published_at=$(jq -r '.published_at' <<< "$release")
                if [[ -n "$date1" && "$published_at" > "$date1" ]]; then
                    date1=$published_at
                fi
            else
                date1=''
            fi
            ;;
        latest)
            # Keep the existing legacy Stable release check for Morphe, Anddea and Piko.
            date1=$(jq -r 'first(.[] | select(.draft == false and .prerelease == false)
                | .assets[] | select(.name | test("\\.(jar|rvp|mpp|reseam)$")) | .updated_at) // empty' <<< "$releases")
            ;;
        *) echo "Unknown check mode: $mode" >&2; exit 1 ;;
    esac
    if [[ "$choice" == "$TVQA_CHOICE" && -n "$date1" ]] && ! tvqa_compatible_asset "$release"; then
        echo "::warning::No compatible stable Free-edition 6zev bundle; skipping $choice"
        echo "::endgroup::"
        continue
    fi
    if [[ -z "$date1" ]]; then
        echo "::warning::No matching published patch asset for $choice; skipping"
    else
        pending=$(jq -r --arg date "$date1" --argjson provider "$provider" '
            . as $assets | $provider.check.assets[] as $apk
            | ([$assets[] | select(.name == $apk) | .updated_at | select(. != null)] | max // "") as $updated
            | select($updated < $date) | $apk' <<< "$output_assets")
        if [[ -n "$pending" ]]; then
            printf 'Missing or outdated APKs:\n%s\n' "$pending"
            selected+=("$choice")
        else
            echo 'All configured APKs are up to date'
        fi
    fi
    echo '::endgroup::'
done <<< "$providers"

printf 'orgs=%s\n' "$(jq -cn '$ARGS.positional' --args "${selected[@]}")" >> "$GITHUB_OUTPUT"
