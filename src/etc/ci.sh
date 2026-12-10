#!/bin/bash
# Check all scheduled providers, reusing authenticated, paginated API responses.
set -euo pipefail
source src/etc/patch-release.sh
repository=${GITHUB_REPOSITORY:-${repository:?Repository is required}}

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
skipped=0
current=0
providers=$(jq -c '.[] | select(.check != null)' src/etc/providers.json)
while IFS= read -r provider; do
    [[ -n "$provider" ]] || continue
    choice=$(jq -r '.choice' <<< "$provider")
    repo=$(jq -r '.check.repo' <<< "$provider")
    mode=$(jq -r '.check.mode' <<< "$provider")
    echo "::group::Check $choice ($repo, $mode)"

    if [[ ! ${releases_by_repo[$repo]+cached} ]]; then
        if [[ "$repo" == https://codeberg.org/* ]]; then
            # Codeberg stable uses the same resolver as the build, without a GitHub token.
            if release=$(patch_release "$repo" stable); then
                releases_by_repo[$repo]=$(jq -c '[.]' <<< "$release")
            else
                releases_by_repo[$repo]='[]'
                echo "::warning::Cannot retrieve releases for $repo; skipping its scheduled checks"
            fi
        elif ! releases_by_repo[$repo]=$(api_pages "repos/$repo/releases?per_page=100"); then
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
                date1=$(jq -r '[.[] | .updated_at // .created_at // empty] | max // empty' <<< "$assets")
                published_at=$(jq -r '.published_at' <<< "$release")
                if [[ $(jq 'length' <<< "$assets") -gt 0 ]]; then
                    # Forgejo attachments expose created_at rather than updated_at.
                    if [[ "$repo" == https://codeberg.org/* ]]; then
                        if [[ -n "$date1" ]]; then
                            date1=$(date -u -d "$date1" '+%Y-%m-%dT%H:%M:%SZ') || date1=''
                        fi
                        published_at=$(date -u -d "$published_at" '+%Y-%m-%dT%H:%M:%SZ') || published_at=''
                    fi
                    if [[ -z "$date1" || "$published_at" > "$date1" ]]; then
                        date1=$published_at
                    fi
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
    if [[ -z "$date1" ]]; then
        echo "::warning::No matching published patch asset for $choice; skipping"
        skipped=$((skipped + 1))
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
            current=$((current + 1))
        fi
    fi
    echo '::endgroup::'
done <<< "$providers"

printf 'Scheduled choices: %s selected, %s up to date, %s skipped\n' "${#selected[@]}" "$current" "$skipped"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    printf '### Scheduled release check\n\n- Providers checked: %s\n- Selected: %s\n- Up to date: %s\n- Skipped: %s\n' \
        "$(jq '[.[] | select(.check != null)] | length' src/etc/providers.json)" "${#selected[@]}" "$current" "$skipped" >> "$GITHUB_STEP_SUMMARY"
    if ((${#selected[@]})); then
        printf '\nSelected providers:\n' >> "$GITHUB_STEP_SUMMARY"
        printf -- '- %s\n' "${selected[@]}" >> "$GITHUB_STEP_SUMMARY"
    fi
fi
printf 'orgs=%s\n' "$(jq -cn '$ARGS.positional' --args "${selected[@]}")" >> "$GITHUB_OUTPUT"
