#!/bin/bash
# Instagram using crimera/piko-ig-lite.
source ./src/build/utils.sh
morphe_requirements "crimera/piko-ig-lite"
get_patches_key "instagram-piko-ig-lite"
detect_version "com.instagram.android" || exit 1
if [[ "$version" == "453.0.0.57.79" ]]; then
    # Piko IG Lite v0.7.0 targets this exact ARM64 build.
    get_apk "com.instagram.android" "instagram-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkmirror" "385914517" || exit 1
else
    get_apk "com.instagram.android" "instagram-arm64-v8a" "bundle" "arm64-v8a" || exit 1
fi
MORPHE_STRICT=1 patch "instagram-arm64-v8a" "piko-ig-lite"
