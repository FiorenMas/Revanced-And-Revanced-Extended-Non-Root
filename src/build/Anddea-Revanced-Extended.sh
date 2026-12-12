#!/bin/bash
# Revanced Extended forked by Anddea. Keep the historical APK names.
source src/build/utils.sh
variant=${BUILD_VARIANT:-stable}
case "$variant" in
    stable|beta) PATCH_CHANNEL="$variant" dl_patch_release "anddea/revanced-patches" ;;
    *) red_log "[-] Unknown Anddea channel: $variant"; exit 1 ;;
esac

# The Reseam bundle has its own default branding patch; legacy MPP names and
# options do not apply to it. Keep the two configurations independent.
selection_suffix=""
case "$(patch_format)" in
    reseam)
        dl_gh "reseam" "Reseam" "latest"
        selection_suffix=-reseam
        ;;
    morphe) dl_gh "morphe-desktop" "MorpheApp" "latest" ;;
    *) red_log "[-] Unsupported Anddea patch bundle"; exit 1 ;;
esac

case "$1" in
    1)
        get_patches_key "youtube-rve-anddea$selection_suffix"
        get_apk "com.google.android.youtube" "youtube-$variant" "apk" || exit 1
        patch "youtube-$variant" "anddea"
        for i in "${!archs[@]}"; do
            # patch clears selection variables; reload for every architecture.
            get_patches_key "youtube-rve-anddea$selection_suffix"
            split_arch "youtube-$variant" "anddea"
        done
        ;;
    2)
        for arch in "${archs[@]}"; do
            get_patches_key "youtube-music-rve-anddea$selection_suffix"
            get_apk "com.google.android.apps.youtube.music" "youtube-music-$variant-$arch" "apk" "$arch" || exit 1
            patch "youtube-music-$variant-$arch" "anddea"
        done
        ;;
    *) red_log "[-] Unknown Anddea target: $1"; exit 1 ;;
esac
