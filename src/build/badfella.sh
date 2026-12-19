#!/bin/bash
# badfella build for TickTick
source ./src/build/utils.sh
#################################################
# Download requirements
provider="XBadFellaX/BadFella-Patches"
morphe_requirements "$provider"
#################################################
# Patch TickTick (Arm64-v8a)
get_patches_key "ticktick-badfella"
if ! versions=$(list_versions_morphe "com.ticktick.task") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible TickTick versions found in patch bundle"
    exit 1
fi

# Read build codes from the same release as the downloaded bundle, not latest/main.
if ! metadata=$(gh api --method GET "repos/$provider/contents/patches-list.json" \
    -f ref="$patch_release_tag" -H 'Accept: application/vnd.github.raw+json') ||
    ! jq -e '.patches | type == "array"' <<< "$metadata" >/dev/null; then
    yellow_log "[!] Release metadata unavailable; using bundle compatibility"
    metadata='{}'
fi

verify_ticktick_stock() {
    local expected=$1 codes=$2 aapt badging
    local apk=./download/ticktick-arm64-v8a.apk
    verify_stock_apk "$apk" "com.ticktick.task" "$expected" "arm64-v8a" || return 1
    [[ -z "$codes" ]] && return 0
    aapt=$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n1)
    [[ -x "$aapt" ]] || return 1
    badging=$("$aapt" dump badging "$apk") || return 1
    grep '^package:' <<< "$badging" | grep -Eq " versionCode='($codes)'" || {
        yellow_log "[!] TickTick stock APK does not match a declared ARM64 build code"
        return 1
    }
}

# A maintainer may supply a verified XAPK for any advertised version.
# The URL and digest travel together; neither is committed or logged.
get_ticktick_override() {
    local expected=$1 codes=$2 url checksum
    local archive=./download/ticktick-arm64-v8a.xapk
    local apk=./download/ticktick-arm64-v8a.apk
    [[ -n "${TICKTICK_STOCK_XAPK:-}" ]] || return 1
    url=$(jq -er --arg v "$expected" 'select(.version == $v) | .url |
        strings | select(startswith("https://"))' <<< "$TICKTICK_STOCK_XAPK") || return 1
    checksum=$(jq -er '.sha256 | strings | ascii_downcase |
        select(test("^[a-f0-9]{64}$"))' <<< "$TICKTICK_STOCK_XAPK") || return 1
    green_log "[+] Trying configured TickTick $expected XAPK"
    if curl --fail --location --silent --proto '=https' --proto-redir '=https' \
        --connect-timeout 30 --max-time 180 --retry 2 --output "$archive" -- "$url" &&
        printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check &&
        java -jar "$APKEditor" m -i "$archive" -o "$apk" &&
        verify_ticktick_stock "$expected" "$codes"; then
        return 0
    fi
    yellow_log "[!] Configured TickTick XAPK failed download or verification"
    rm -f "$archive" "$apk"
    return 1
}

# Try only versions advertised by the selected patch bundle, newest first.
# A stale or unavailable override never replaces the bundle's compatibility.
unset prefer_version near_version
while IFS= read -r candidate; do
    expected=${candidate%% build *}
    if [[ "$candidate" =~ \ build\ ([0-9]+)$ ]]; then
        codes=${BASH_REMATCH[1]}
    else
        codes=$(jq -r --arg v "$expected" '[.patches[]? | .compatiblePackages[]? |
            select(.packageName == "com.ticktick.task") | .targets[]? |
            select(.version == $v) | .versionCodes.ARM64_V8A |
            select(type == "number") | tostring | select(test("^[0-9]+$"))]
            | unique | join("|")' <<< "$metadata") || codes=""
    fi
    version=$expected
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm,xapk} || exit 1
    if get_ticktick_override "$expected" "$codes" ||
        { get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkpure" &&
          verify_ticktick_stock "$expected" "$codes"; }; then
        patch "ticktick-arm64-v8a" "badfella"
        exit $?
    fi
    version=$expected
    rm -f ./download/ticktick-arm64-v8a.{apk,apkm,xapk} || exit 1
    if get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkmirror" "$codes" &&
        verify_ticktick_stock "$expected" "$codes"; then
        patch "ticktick-arm64-v8a" "badfella"
        exit $?
    fi
    yellow_log "[!] TickTick $candidate unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

red_log "[-] Could not download any compatible TickTick ARM64 APK"
exit 1
