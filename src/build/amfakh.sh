#!/bin/bash
# amfakh build for Smart Life
source ./src/build/utils.sh
#################################################
# Download requirements
provider="amfakh/fakh-patches"
morphe_requirements "$provider"
#################################################
# Patch Smart Life (ARM64-v8a + ARMv7a)
get_patches_key "smart-life-amfakh"
pkg="com.tuya.smartlife"
if ! versions=$(list_versions_morphe "$pkg") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible Smart Life versions found in patch bundle"
    exit 1
fi
unset prefer_version near_version
candidate=$(printf '%s\n' "$versions" | sort -V | tail -n1)
version=${candidate%% build *}

# Prefer an explicit build code from the bundle. Otherwise read the app's
# documented targets at the same release tag (generated JSON may lag the tag).
if [[ "$candidate" =~ \ build\ ([0-9]+)$ ]]; then
    codes=${BASH_REMATCH[1]}
else
    readme=$(gh api -H 'Accept: application/vnd.github.raw+json' \
        "repos/$provider/contents/apps/smartlife/README.md?ref=$patch_release_tag") || exit 1
    codes=$(awk -F '|' -v pkg="$pkg" -v v="$version" '
        {
            package = $3
            gsub(/[[:space:]`]/, "", package)
            if (package != pkg) next
            n = split($4, targets, "`")
            for (i = 2; i <= n; i += 2) {
                prefix = v "-"
                if (index(targets[i], prefix) != 1) continue
                code = substr(targets[i], length(prefix) + 1)
                if (code ~ /^[0-9]+$/) print code
            }
        }
    ' <<< "$readme" | sort -rnu)
fi
if [[ -z "$codes" ]]; then
    red_log "[-] No documented Smart Life build code for $version ($patch_release_tag)"
    exit 1
fi

# Keep the newest compatible version; try only its documented build codes.
while IFS= read -r code; do
    green_log "[+] Smart Life $version build $code ($patch_release_tag)"
    if get_apk "$pkg" "smart-life" "bundle" "" "" "" "apkpure-first" "$code"; then
        patch "smart-life" "amfakh"
        exit $?
    fi
done <<< "$codes"
red_log "[-] No compatible Smart Life stock APK available for $version ($patch_release_tag)"
exit 1
