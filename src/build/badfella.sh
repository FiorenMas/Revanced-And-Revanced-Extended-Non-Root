#!/bin/bash
# badfella build for TickTick
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "XBadFellaX/BadFella-Patches"
#################################################
# Patch TickTick (Arm64-v8a)
if ! versions=$(list_versions_morphe "com.ticktick.task") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible TickTick versions found in patch bundle"
    exit 1
fi

# Try supported versions in descending order, without selecting an arbitrary older APK.
while IFS= read -r candidate; do
    [[ -n "$candidate" ]] || continue
    version=$candidate
    output="./release/ticktick-arm64-v8a$patch_suffix-badfella.apk"
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm} "$output" || exit 1
    if get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" &&
        verify_stock_apk ./download/ticktick-arm64-v8a.apk com.ticktick.task "$candidate" arm64-v8a; then
        if (export MORPHE_STRICT=1; get_patches_key "ticktick-badfella" && patch "ticktick-arm64-v8a" "badfella") && [[ -s "$output" ]]; then
            green_log "[+] TickTick patched successfully: $candidate"
            exit 0
        fi
        rm -f "$output" || exit 1
    fi
    yellow_log "[!] TickTick $candidate unavailable, invalid or failed strict patching; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

red_log "[-] No compatible TickTick ARM64 APK downloaded and patched successfully"
exit 1
