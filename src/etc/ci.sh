#!/bin/bash

# Check new patch:
get_date() {
	json=$(wget -qO- "https://api.github.com/repos/$1/releases")
	case "$2" in
		latest)
			updated_at=$(echo "$json" | jq -r 'first(.[] | select(.prerelease == false) | .assets[] | select(.name | test("'$3'")) | .updated_at)')
			;;
		prerelease)
			updated_at=$(echo "$json" | jq -r 'first(.[] | select(.prerelease == true) | .assets[] | select(.name | test("'$3'")) | .updated_at)')
			;;
		*)
			updated_at=$(echo "$json" | jq -r 'first(.[] | select(.tag_name == "'$2'") | .assets[] | select(.name | test("'$3'")) | .updated_at)')
			;;
	esac
	echo "$updated_at"
}

checker(){
	local date1 date2 date1_sec date1_sec repo=$1 ur_repo=$repository check=$3
	date1=$(get_date "$repo" "$2" "^(.*\\\.jar|.*\\\.rvp|.*\\\.mpp|.*\\\.reseam)$")
	date2=$(get_date "$ur_repo" "all" "$check")
	date1_sec=$(date -d "$date1" +%s)
	date2_sec=$(date -d "$date2" +%s)
	if [ -z "$date2" ] || [ "$date1_sec" -gt "$date2_sec" ]; then
		echo "new_patch=1" >> $GITHUB_OUTPUT
		echo -e "\e[32mNew patch, building...\e[0m"
	elif [ "$date1_sec" -lt "$date2_sec" ]; then
		echo "new_patch=0" >> $GITHUB_OUTPUT
		echo -e "\e[32mOld patch, not build.\e[0m"
	fi
}
# The new channels compare their own APK assets in the shared output release.
check_patch_channel() {
    local repo=$1 channel=${2#patch-} release assets date1 pending release_id published_at
    shift 2
    release=$(patch_release "$repo" "$channel") || { echo "No $channel release for $repo; skipping"; return 1; }
    assets=$(patch_assets "$channel" <<< "$release") || return 1
    date1=$(jq -r '[.[].updated_at | select(. != null)] | max // empty' <<< "$assets") || return 1
    if [ -z "$date1" ]; then
        echo "No patch asset for $repo ($channel); skipping"
        return 1
    fi
    published_at=$(jq -r '.published_at' <<< "$release") || return 1
    [[ "$published_at" > "$date1" ]] && date1=$published_at

    # The output release has many APKs; paginate its assets and match the exact name.
    release_id=$(set -o pipefail; gh api --paginate "repos/$repository/releases?per_page=100" | jq -sr '
        add | [.[] | select(.tag_name == "all" and .draft == false) | .id] | first // empty
    ') || { echo "Cannot check output release; skipping"; return 1; }
    if [ -n "$release_id" ]; then
        pending=$(set -o pipefail; gh api --paginate "repos/$repository/releases/$release_id/assets?per_page=100" | jq -sr --arg date "$date1" '
            add as $assets | $ARGS.positional[] as $apk
            | ([$assets[] | select(.name == $apk) | .updated_at | select(. != null)] | max // "") as $updated
            | select($updated < $date) | $apk
        ' --args "$@") || { echo "Cannot check output assets; skipping"; return 1; }
    else
        pending=$(printf '%s\n' "$@")
    fi
    if [ -n "$pending" ]; then
        echo "Missing or outdated $channel APKs for $repo:"
        printf '%s\n' "$pending"
        return 0
    fi
    echo "All requested $channel APKs for $repo are up to date"
    return 1
}

case "$2" in
    patch-stable|patch-beta)
        source ./src/etc/patch-release.sh
        if check_patch_channel "$@"; then
            echo "new_patch=1" >> "$GITHUB_OUTPUT"
        else
            echo "new_patch=0" >> "$GITHUB_OUTPUT"
        fi
        ;;
    *) checker "$@" ;;
esac
