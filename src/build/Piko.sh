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
    1)
        get_patches_key "twitter-piko"
        get_apk "com.twitter.android" "twitter-$variant" "bundle" || exit 1
        patch "twitter-$variant" "piko"
        ;;
    2)
        get_patches_key "instagram-piko"
        detect_version "com.instagram.android" || exit 1
        if [[ "$version" == "456.0.0.53.78" ]]; then
            # Piko targets this specific ARM64 build of Instagram 456.
            get_apk "com.instagram.android" "$instagram" "bundle" "arm64-v8a" "" "" "apkmirror" "386214534" || exit 1
        else
            get_apk "com.instagram.android" "$instagram" "bundle" "arm64-v8a" "120-640dpi" "Android 9.0+" || exit 1
        fi
        patch "$instagram" "piko"
        ;;
    *) red_log "[-] Unknown Piko target: $1"; exit 1 ;;
esac
