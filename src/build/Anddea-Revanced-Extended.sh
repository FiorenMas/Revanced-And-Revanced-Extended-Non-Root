#!/bin/bash
# Revanced Extended forked by Anddea. Keep the historical APK names.
source src/build/utils.sh
variant=${BUILD_VARIANT:-stable}
case "$variant" in
    stable) dl_gh "revanced-patches" "anddea" "latest" ;;
    beta) PATCH_CHANNEL=beta dl_patch_release "anddea/revanced-patches" ;;
    *) red_log "[-] Unknown Anddea channel: $variant"; exit 1 ;;
esac
dl_gh "reseam" "Reseam" "latest"

case "$1" in
    1)
        get_patches_key "youtube-rve-anddea"
        get_apk "com.google.android.youtube" "youtube-$variant" "apk" || exit 1
        patch "youtube-$variant" "anddea"
        for i in "${!archs[@]}"; do
            # Preserve the existing Beta selection reload before architecture builds.
            if [[ "$variant" == beta ]]; then get_patches_key "youtube-rve-anddea"; fi
            split_arch "youtube-$variant" "anddea"
        done
        ;;
    2)
        for arch in "${archs[@]}"; do
            get_patches_key "youtube-music-rve-anddea"
            get_apk "com.google.android.apps.youtube.music" "youtube-music-$variant-$arch" "apk" "$arch" || exit 1
            patch "youtube-music-$variant-$arch" "anddea"
        done
        ;;
    *) red_log "[-] Unknown Anddea target: $1"; exit 1 ;;
esac
