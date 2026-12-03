#!/bin/bash
# badfella build for TickTick
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "XBadFellaX/BadFella-Patches"
#################################################
# Patch TickTick (Arm64-v8a)
get_patches_key "ticktick-badfella"
if ! versions=$(list_versions_morphe "com.ticktick.task") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible TickTick versions found in patch bundle"
    exit 1
fi

# Try supported versions in descending order, without selecting an arbitrary older APK.
while IFS= read -r version; do
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm} || exit 1
    if get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" && [[ -s ./download/ticktick-arm64-v8a.apk ]]; then
        patch "ticktick-arm64-v8a" "badfella"
        exit $?
    fi
    yellow_log "[!] TickTick $version unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

red_log "[-] Could not download any compatible TickTick ARM64 APK"
exit 1
