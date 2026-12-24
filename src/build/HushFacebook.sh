#!/bin/bash
# BiliRoamingM build for chinese only
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "SysAdminDoc/Hushfacebook"
#################################################
# Patch Facebook:
get_patches_key "HushFacebook"
readme=$(gh api -H 'Accept: application/vnd.github.raw+json' \
    "repos/SysAdminDoc/HushFacebook/contents/README.md?ref=$patch_release_tag") || exit 1
sixtyfour=$(awk -F '|' '/^[[:space:]]*\|[[:space:]]*64-bit phones[[:space:]]*\|/ {print $3}' <<< "$readme")
codes=$(grep -oE '`[0-9]+`' <<< "$sixtyfour" | tr -d '`' | paste -sd '|')
dpi=$(grep -oE '\([0-9]+(-[0-9]+)?dpi\)' <<< "$sixtyfour" | head -1 | tr -d '()')
[[ -n "$codes" && -n "$dpi" ]] || { echo "[-] Could not find 64-bit build info in README" >&2; exit 1; }
get_apk "com.facebook.katana" "facebook-arm64-v8a" "bundle" "arm64-v8a" "$dpi" "Android 11+" "apkmirror" "$codes" || exit 1
patch "facebook-arm64-v8a" "hushfacebook"
