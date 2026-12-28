#!/bin/bash
# Google Photos build using GPhotos Ultimate Morphe Patches
source ./src/build/utils.sh
morphe_requirements "mjyoke1111/gphotos-ultimate"

detect_version "com.google.android.apps.photos"
if [[ -z "$version" ]]; then
    red_log "[-] No compatible Google Photos version found in GPhotos Ultimate"
    exit 1
fi

get_patches_key "gg-photos-gphotos-ultimate"
get_apk "com.google.android.apps.photos" "gg-photos-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkmirror" || exit 1
MORPHE_STRICT=1 patch "gg-photos-arm64-v8a" "gphotos-ultimate"
