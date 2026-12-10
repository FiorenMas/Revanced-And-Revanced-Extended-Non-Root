#!/bin/bash
# browzomje build
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "browzomje/browzomje-patches"
#################################################
# Patch Pinterest
get_patches_key "pinterest-browzomje"
if ! versions=$(list_versions_morphe "com.pinterest") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible version found for com.pinterest"
    exit 1
fi

downloaded=false
while IFS= read -r candidate; do
    version=$candidate
    rm -f ./download/pinterest.{apk,apkm} || exit 1
    if get_apk "com.pinterest" "pinterest" "apk" &&
        verify_stock_apk ./download/pinterest.apk com.pinterest "$candidate"; then
        downloaded=true
        break
    fi
    yellow_log "[!] Pinterest $candidate unavailable or invalid; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

if [[ "$downloaded" == false ]]; then
    red_log "[-] No compatible Pinterest APK available on APKMirror"
    exit 1
fi
patch "pinterest" "browzomje"
