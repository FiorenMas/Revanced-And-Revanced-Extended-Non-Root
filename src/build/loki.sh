#!/bin/bash
# Google Photos build using Loki Patches
source ./src/build/utils.sh
morphe_requirements "lokesh-sparrow/loki-patches"

# Use a compatible version from the selected bundle; never silently use latest.
detect_version "com.google.android.apps.photos"
if [[ -z "$version" ]]; then
    red_log "[-] No compatible Google Photos version found in Loki Patches"
    exit 1
fi
get_patches_key "gg-photos-loki"
get_apk "com.google.android.apps.photos" "gg-photos-arm64-v8a" "bundle" "arm64-v8a" "" "Android 10+" || exit 1
MORPHE_STRICT=1 patch "gg-photos-arm64-v8a" "loki"
