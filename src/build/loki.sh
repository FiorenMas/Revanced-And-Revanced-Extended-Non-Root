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
MORPHE_STRICT=1 patch_app "gg-photos-loki" "loki" "com.google.android.apps.photos" "gg-photos-arm64-v8a" "bundle" "arm64-v8a" "" "Android 10+"
