#!/bin/bash
# amfakh build for Smart Life
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "amfakh/fakh-patches"
#################################################
# Patch Smart Life (ARM64-v8a + ARMv7a)
get_patches_key "smart-life-amfakh"
if ! versions=$(morphe_version_candidates "com.tuya.smartlife"); then
    red_log "[-] No compatible Smart Life versions found in patch bundle"
    exit 1
fi
unset prefer_version
while IFS=$'\t' read -r version codes; do
    rm -f ./download/smart-life.{apk,apkm,xapk} || exit 1
    if get_apk "com.tuya.smartlife" "smart-life" "bundle" "" "" "" "apkpure-first" "$codes"; then
        patch "smart-life" "amfakh"
        exit $?
    fi
    yellow_log "[!] Smart Life $version unavailable; trying next compatible version"
done <<< "$versions"
red_log "[-] Could not download any compatible Smart Life APK"
exit 1
