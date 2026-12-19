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

# These pinned archives apply only to the advertised 8.3.2.0 candidate.
verify_ticktick_8320() {
    local aapt badging
    [[ -n "${ANDROID_HOME:-}" ]] || return 1
    aapt=$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n1)
    [[ -x "$aapt" ]] || return 1
    badging=$("$aapt" dump badging "$1") || return 1
    grep '^package:' <<< "$badging" | grep -Fq " versionCode='8320'" &&
        unzip -Z1 "$1" | grep -Fxq 'lib/arm64-v8a/libmmkv.so'
}

get_ticktick_xapk() {
    local url=$1 checksum=$2 source=$3
    local archive=./download/ticktick-arm64-v8a.xapk
    local apk=./download/ticktick-arm64-v8a.apk
    green_log "[+] Trying TickTick 8.3.2.0 from $source"
    rm -f "$archive" "$apk" || return 1
    if curl --fail --location --silent --proto '=https' --proto-redir '=https' \
        --connect-timeout 30 --max-time 180 --retry 2 --output "$archive" -- "$url" &&
        printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check &&
        java -jar "$APKEditor" m -i "$archive" -o "$apk" &&
        verify_stock_apk "$apk" "com.ticktick.task" "8.3.2.0" "arm64-v8a" &&
        verify_ticktick_8320 "$apk"; then
        return 0
    fi
    yellow_log "[!] $source download, checksum, merge or stock verification failed"
    rm -f "$archive" "$apk"
    return 1
}

get_ticktick_8320() {
    local url token
    # PureApps supplies a browser-generated download URL, not a fixed file URL.
    if [[ -n "${TICKTICK_STOCK_XAPK_URL:-}" ]] &&
        get_ticktick_xapk "$TICKTICK_STOCK_XAPK_URL" \
            '660442a9064388f4de0842faffc52eea30c5fa1585a318cce7f36a1ad8fae192' PureApps; then
        return 0
    fi

    # The provider also verified this version on Uptodown (ARM64 + ARMv7).
    # Only use the public download token if the page exposes one.
    url='https://ticktick.en.uptodown.com/android/download/1253779612'
    token=$(curl --fail --location --silent --show-error --max-time 30 -- "$url" |
        "$pup" '#detail-download-button attr{data-url}')
    if [[ "$token" =~ ^[A-Za-z0-9_=/+-]+$ ]]; then
        get_ticktick_xapk "https://dw.uptodown.com/dwn/$token" \
            'ccb5cc4ca69dfe7d8e27d5869b5a8bdd733cb900ab7d9dded242c63180548433' Uptodown && return 0
    fi
    yellow_log "[!] Verified TickTick XAPK sources unavailable; trying APKPure"
    if get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkpure" &&
        verify_ticktick_8320 ./download/ticktick-arm64-v8a.apk; then
        return 0
    fi

    yellow_log "[!] APKPure failed TickTick 8.3.2.0 checks; trying APKMirror"
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm,xapk} || return 1
    version=8.3.2.0
    get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkmirror" "8320" &&
        verify_stock_apk ./download/ticktick-arm64-v8a.apk "com.ticktick.task" "8.3.2.0" "arm64-v8a" &&
        verify_ticktick_8320 ./download/ticktick-arm64-v8a.apk
}

# Try only versions advertised by the selected patch bundle, newest first.
# The shared APKPure-first mode verifies the downloaded package, version and ABI
# and tries APKMirror for the same version if APKPure cannot supply it.
unset prefer_version
while IFS= read -r candidate; do
    version=$candidate
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm,xapk} || exit 1
    if [[ "$version" == "8.3.2.0" ]]; then
        if get_ticktick_8320; then
            patch "ticktick-arm64-v8a" "badfella"
            exit $?
        fi
    elif get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkpure-first"; then
        patch "ticktick-arm64-v8a" "badfella"
        exit $?
    fi
    yellow_log "[!] TickTick $candidate unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

red_log "[-] Could not download any compatible TickTick ARM64 APK"
exit 1
