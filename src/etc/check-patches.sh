#!/usr/bin/env bash
set -euo pipefail

source src/etc/patch-release.sh
config=src/etc/patch-providers.json
repository=${repository:-${GITHUB_REPOSITORY:?}}
: "${GITHUB_OUTPUT:?}"

jq -e '.providers | type == "array"' "$config" >/dev/null

if ! output_releases=$(gh api --paginate "repos/$repository/releases?per_page=100" | jq -s 'add // []'); then
    echo "Unable to read the output releases; scheduled selection skipped."
    echo 'orgs=[]' >> "$GITHUB_OUTPUT"
    exit 0
fi

output_id=$(jq -r '[.[] | select(.tag_name == "all" and .draft == false) | .id] | first // empty' <<< "$output_releases")
output_assets='{}'
if [ -n "$output_id" ]; then
    if ! output_assets=$(gh api --paginate "repos/$repository/releases/$output_id/assets?per_page=100" |
        jq -s 'add // [] | map(select(.name != null) | {key: .name, value: (.updated_at // "")}) | from_entries'); then
        echo "Unable to read the output APK assets; scheduled selection skipped."
        echo 'orgs=[]' >> "$GITHUB_OUTPUT"
        exit 0
    fi
fi

selected='[]'
repos=$(jq -r '[.providers[] | .repo? // empty] | unique[]' "$config")
while IFS= read -r repo; do
    [ -n "$repo" ] || continue
    if ! releases=$(gh api --paginate "repos/$repo/releases?per_page=100" | jq -s 'add // []'); then
        echo "Unable to read patch releases from $repo; skipping this source."
        continue
    fi

    provider_checks=$(jq -c --arg repo "$repo" '
        [.providers[] as $provider
            | select($provider.repo == $repo)
            | $provider.channels | to_entries[] as $channel
            | $channel.value[] as $choice
            | select(($choice.apks // []) | length > 0)
            | {
                choice: ($choice.label // if $channel.key == "beta"
                    then $provider.name + " Beta" else $provider.name end),
                mode: ($choice.release // ("patch-" + $channel.key)),
                apks: $choice.apks
            }
        ]' "$config")

    while IFS= read -r provider; do
        choice=$(jq -r '.choice' <<< "$provider")
        mode=$(jq -r '.mode' <<< "$provider")

        if [ "$mode" = latest ]; then
            source_date=$(jq -r '
                ([.[] | select(.draft == false and .prerelease == false)
                    | {published_at, id, assets}] | sort_by(.published_at, .id) | last) as $release
                | [$release.assets[]? | select(.name | test("\\.(jar|rvp|mpp|reseam)$"))
                    | .updated_at | select(. != null)] | max // empty
            ' <<< "$releases")
        else
            channel=${mode#patch-}
            if ! release=$(patch_release_from_json "$releases" "$channel"); then
                echo "No $channel patch release for $repo; skipping $choice."
                continue
            fi
            assets=$(patch_assets "$channel" <<< "$release")
            source_date=$(jq -r '[.[].updated_at | select(. != null)] | max // empty' <<< "$assets")
            if [ -z "$source_date" ]; then
                echo "No patch bundle assets for $repo ($channel); skipping $choice."
                continue
            fi
            published_at=$(jq -r '.published_at // empty' <<< "$release")
            if [[ "$published_at" > "$source_date" ]]; then
                source_date=$published_at
            fi
        fi

        if [ -z "$source_date" ]; then
            echo "No published patch asset for $repo; skipping $choice."
            continue
        fi

        outdated_apk=''
        while IFS= read -r apk; do
            output_date=$(jq -r --arg apk "$apk" '.[$apk] // empty' <<< "$output_assets")
            if [ -z "$output_date" ] || [[ "$output_date" < "$source_date" ]]; then
                outdated_apk=$apk
                break
            fi
        done < <(jq -r '.apks[]' <<< "$provider")

        if [ -n "$outdated_apk" ]; then
            selected=$(jq -cn --argjson selected "$selected" --arg choice "$choice" '$selected + [$choice] | unique')
            echo "Selected $choice ($mode): $outdated_apk is missing or outdated."
        fi
    done <<< "$(jq -c '.[]' <<< "$provider_checks")"
done <<< "$repos"

selected=$(jq -cn --slurpfile config "$config" --argjson selected "$selected" '
    [$config[0].providers[] as $provider
        | $provider.channels | to_entries[] as $channel
        | $channel.value[] as $choice
        | ($choice.label // if $channel.key == "beta"
            then $provider.name + " Beta" else $provider.name end) as $label
        | select($selected | index($label))
        | $label
    ]
')
echo "orgs=$selected" >> "$GITHUB_OUTPUT"
echo "Selected provider choices: $selected"
