#!/bin/bash
# Messenger using SysAdminDoc/HushMessenger.
source ./src/build/utils.sh
morphe_requirements "SysAdminDoc/HushMessenger"
get_patches_key "messenger-hushmessenger"
readme=$(gh api -H 'Accept: application/vnd.github.raw+json' \
    "repos/SysAdminDoc/HushMessenger/contents/README.md?ref=$patch_release_tag") || exit 1
codes=$(awk -F '|' '/^[[:space:]]*\|[[:space:]]*Icons for every screen density \(nodpi\)[[:space:]]*\|/ {print $3}' <<< "$readme" |
    sed 's/and armeabi-v7a.*//' | grep -oE '`[0-9]+`' | tr -d '`' | paste -sd '|')
[[ -n "$codes" ]] || { echo "[-] Could not find nodpi version codes in README" >&2; exit 1; }
get_apk "com.facebook.orca" "messenger-arm64-v8a" "apk" "arm64-v8a" "nodpi" "" "apkmirror" "$codes" || exit 1
MORPHE_STRICT=1 patch "messenger-arm64-v8a" "hushmessenger"
