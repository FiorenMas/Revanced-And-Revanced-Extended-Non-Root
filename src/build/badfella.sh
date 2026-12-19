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

# The release-tag metadata describes the same bundle, not the stable README.
metadata=$(curl -fsSL --connect-timeout 15 --max-time 30 \
    "https://raw.githubusercontent.com/$provider/$patch_release_tag/patches-list.json") || metadata='{}'
if ! jq -e '.patches | type == "array"' <<< "$metadata" >/dev/null; then
    yellow_log "[!] Release build-code metadata unavailable; using bundle compatibility"
    metadata='{}'
fi

apk=./download/ticktick-arm64-v8a.apk
archive=./download/ticktick-arm64-v8a.xapk
build_tools=$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n1)
if [[ ! -x "$build_tools" || ! -x "${build_tools%/*}/apksigner" ]]; then
    red_log "[-] Android build tools required to verify stock TickTick"
    exit 1
fi

verify_ticktick() {
    local expected=$1 codes=$2 badging
    verify_stock_apk "$apk" "com.ticktick.task" "$expected" "arm64-v8a" || return 1
    badging=$("$build_tools" dump badging "$apk") || return 1
    if [[ -n "$codes" ]]; then
        grep '^package:' <<< "$badging" | grep -Eq " versionCode='($codes)'" || return 1
    fi
    # The patch provider requires the native storage library, not just an ABI label.
    unzip -Z1 "$apk" | grep -Fx 'lib/arm64-v8a/libmmkv.so' || return 1
}

# Verify all APK signatures before combining third-party splits. The publisher
# certificate is an identity trust anchor, independent of app or patch version.
verify_ticktick_archive() {
    python3 ./src/build/helper/verify_ticktick_archive.py "$archive" "${build_tools%/*}/apksigner"
}

browser_ready=0
browser_path=
get_ticktick_browser() {
    local source=$1 expected=$2 codes=$3
    if [[ "$browser_ready" == 0 ]]; then
        # GitHub-hosted Ubuntu runners already ship Chrome and Chromium.
        # Do not download Playwright's browser build for the runner OS.
        if ! browser_path=$(command -v google-chrome || command -v google-chrome-stable ||
            command -v chromium || command -v chromium-browser); then
            browser_ready=-1
            yellow_log "[!] No installed Chrome or Chromium found for TickTick downloads"
            return 1
        fi
        green_log "[+] Using installed browser: $browser_path"
        if ! "$browser_path" --version ||
            ! python3 -m venv ./ticktick-browser ||
            ! ./ticktick-browser/bin/python -m pip install 'playwright==1.66.1'; then
            browser_ready=-1
            yellow_log "[!] TickTick browser setup failed"
            return 1
        fi
        browser_ready=1
    fi
    [[ "$browser_ready" == 1 ]] || return 1
    green_log "[+] Trying $source for TickTick $expected"
    timeout 300 ./ticktick-browser/bin/python ./src/build/helper/ticktick_download.py "$source" "$expected" "$archive" "$browser_path" &&
        verify_ticktick_archive &&
        java -jar "$APKEditor" m -i "$archive" -o "$apk" &&
        verify_ticktick "$expected" "$codes"
}

# Try only versions advertised by the selected patch bundle, newest first.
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
            | unique | join("|")' <<< "$metadata") || exit 1
    fi
    for source in apkpure pureapps uptodown apkmirror; do
        version=$expected
        rm -f ./download/ticktick-arm64-v8a.{apk,apkm,xapk} || exit 1
        case "$source" in
            apkpure|apkmirror)
                get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a" "" "" "$source" "$codes" &&
                    verify_ticktick "$expected" "$codes" ;;
            *) get_ticktick_browser "$source" "$expected" "$codes" ;;
        esac
        if [[ $? == 0 ]]; then
            version=$expected
            patch "ticktick-arm64-v8a" "badfella"
            exit $?
        fi
        yellow_log "[!] $source did not provide valid TickTick $expected ARM64 stock input"
    done
    yellow_log "[!] TickTick $candidate unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

red_log "[-] Could not download any compatible TickTick ARM64 APK"
exit 1
