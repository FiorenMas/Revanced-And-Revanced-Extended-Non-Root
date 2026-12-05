#!/bin/bash
# Twitter and Instagram using Piko patches. Keep the historical APK names.
source src/build/utils.sh
variant=${BUILD_VARIANT:-stable}
dl_gh "morphe-desktop" "MorpheApp" "latest"
case "$variant" in
    stable)
        dl_gh "piko" "crimera" "latest"
        instagram="instagram-arm64-v8a"
        ;;
    beta)
        PATCH_CHANNEL=beta dl_patch_release "crimera/piko"
        instagram="instagram-beta-arm64-v8a"
        ;;
    *) red_log "[-] Unknown Piko channel: $variant"; exit 1 ;;
esac
case "$1" in
    1) patch_app "twitter-piko" "piko" "com.twitter.android" "twitter-$variant" "bundle" ;;
    2) patch_app "instagram-piko" "piko" "com.instagram.android" "$instagram" "bundle" "arm64-v8a" "120-640dpi" "Android 9.0+" ;;
    *) red_log "[-] Unknown Piko target: $1"; exit 1 ;;
esac
