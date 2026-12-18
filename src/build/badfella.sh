#!/bin/bash
# badfella build for TickTick
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "XBadFellaX/BadFella-Patches"
#################################################
# Patch TickTick (Arm64-v8a)
get_patches_key "ticktick-badfella"
if ! versions=$(list_versions_morphe "com.ticktick.task") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible TickTick versions found in patch bundle"
    exit 1
fi

# Try only versions advertised by the selected patch bundle, newest first.
# The shared APKPure-first mode verifies the downloaded package, version and ABI
# and tries APKMirror for the same version if APKPure cannot supply it.
unset prefer_version
while IFS= read -r candidate; do
    version=$candidate
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm,xapk} || exit 1
    if get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkpure-first"; then
        patch "ticktick-arm64-v8a" "badfella"
        exit $?
    fi
    yellow_log "[!] TickTick $candidate unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

red_log "[-] Could not download any compatible TickTick ARM64 APK"
exit 1
