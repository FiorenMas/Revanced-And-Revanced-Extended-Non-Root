#!/bin/bash
# Google Photos build using Kasimeka Morphe Patches
source ./src/build/utils.sh
morphe_requirements "kasimeka/morphe-patches"

detect_version "com.google.android.apps.photos"
if [[ -z "$version" ]]; then
    red_log "[-] No compatible Google Photos version found in Kasimeka patches"
    exit 1
fi
get_patches_key "gg-photos-kasimeka"
# Use APKMirror for the version detected from the selected patch bundle.
get_apk "com.google.android.apps.photos" "gg-photos-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkmirror" || exit 1
MORPHE_STRICT=1 patch "gg-photos-arm64-v8a" "kasimeka"
