#!/bin/bash
# Messenger using SysAdminDoc/HushMessenger.
source ./src/build/utils.sh
morphe_requirements "SysAdminDoc/HushMessenger"
get_patches_key "messenger-hushmessenger"
# The release documents exact stock builds; a version name alone is not enough.
# Use the same tag as the downloaded bundle, never a locally pinned build code.
readme=$(gh api -H 'Accept: application/vnd.github.raw+json' \
    "repos/SysAdminDoc/HushMessenger/contents/README.md?ref=$patch_release_tag") || exit 1
codes=$(awk -F '|' '/^[[:space:]]*\|[[:space:]]*Version codes, arm64-v8a[[:space:]]*\|/ {print $3}' <<< "$readme" |
    grep -oE '`[0-9]+`' | tr -d '`' | paste -sd '|')
if [[ ! "$codes" =~ ^[0-9]+(\|[0-9]+)*$ ]]; then
    red_log "[-] No documented arm64 Messenger build codes for $patch_release_tag"
    exit 1
fi
get_apk "com.facebook.orca" "messenger-arm64-v8a" "apk" "arm64-v8a" "" "" "apkmirror" "$codes" || exit 1
# Check the downloaded manifest too: listing text alone is not authoritative.
aapt=$(find "${ANDROID_HOME:?Android SDK required}/build-tools" -type f -name aapt | sort -V | tail -n1)
if [[ -z "$aapt" ]] || ! badging=$("$aapt" dump badging ./download/messenger-arm64-v8a.apk) ||
    ! grep -Eq "^package: .*versionCode='($codes)'" <<< "$badging" ||
    ! verify_stock_apk ./download/messenger-arm64-v8a.apk com.facebook.orca "$version" arm64-v8a; then
    red_log "[-] Downloaded Messenger APK is not a documented compatible build"
    exit 1
fi
MORPHE_STRICT=1 patch "messenger-arm64-v8a" "hushmessenger"
