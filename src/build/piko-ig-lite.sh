#!/bin/bash
# Instagram using crimera/piko-ig-lite.
source ./src/build/utils.sh
morphe_requirements "crimera/piko-ig-lite"
get_patches_key "instagram-piko-ig-lite"
get_apk "com.instagram.android" "instagram-arm64-v8a" "bundle" "arm64-v8a" || exit 1
MORPHE_STRICT=1 patch "instagram-arm64-v8a" "piko-ig-lite"
