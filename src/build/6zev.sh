#!/bin/bash
# tvQuickActions Pro: match a tested stock version to a developer-hosted APK.
source ./src/build/utils.sh
set -o pipefail
morphe_requirements "6zev/morphe-patches"

# Read the compatibility table at the exact tag of the downloaded bundle.
# The CLI metadata may leave versions unrestricted even for version-specific patches.
if ! readme=$(gh api -H 'Accept: application/vnd.github.raw+json' \
    "repos/6zev/morphe-patches/contents/README.md?ref=$patch_release_tag"); then
    red_log "[-] Cannot read compatibility notes for $patch_release_tag"
    exit 1
fi
supported=$(awk '/^## .*Supported versions/ { found=1; next } found && /^## / { exit } found' <<< "$readme" |
    sed -nE 's/^\|[[:space:]]*([0-9]+(\.[0-9]+)+)([[:space:]]+\(([0-9]+)\))?[[:space:]]*\|[[:space:]]*✅.*/\1 \4/p' |
    sort -V | tail -n1)
if [[ -z "$supported" ]]; then
    red_log "[-] No explicitly supported tvQuickActions Pro version for $patch_release_tag"
    exit 1
fi
read -r stock_version stock_code <<< "$supported"

# Discover the actual link (and build number) from the official changelog.
# Never guess a version code, use a Free APK, or silently select an older release.
if ! changelog=$(wget -qO- --https-only --timeout=30 --tries=3 'https://tvdevinfo.com/tvquickactions/changelog/'); then
    red_log "[-] Cannot read the tvQuickActions changelog"
    exit 1
fi
links=$("$pup" 'a attr{href}' <<< "$changelog") || exit 1
version_pattern=${stock_version//./\\.}
if ! urls=$(sed -nE 's@^/(tvQuickActions_Pro_v[^/]+\.apk)$@https://tvdevinfo.com/\1@p; /^https:\/\/tvdevinfo\.com\//p' <<< "$links" |
    grep -E "^https://tvdevinfo\.com/tvQuickActions_Pro_v${version_pattern}_${stock_code:-[0-9]+}\.apk$" | sort -u) ||
    [[ -z "$urls" || "$urls" == *$'\n'* ]]; then
    red_log "[-] No unique official Pro APK for $stock_version ${stock_code:-}"
    exit 1
fi
stock_code=${urls##*_}
stock_code=${stock_code%.apk}
green_log "[+] tvQuickActions Pro $stock_version ($stock_code)"

app=tvquickactions-pro
apk="./download/$app.apk"
wget -nv --https-only --timeout=30 --tries=3 -O "$apk" "$urls" || exit 1

# Verify the actual package, version name and version code before patching.
aapt=$(find "${ANDROID_HOME:?Android SDK required}/build-tools" -type f -name aapt | sort -V | tail -n1)
if [[ -z "$aapt" ]] || ! badging=$("$aapt" dump badging "$apk") ||
    ! grep -Fq "package: name='dev.vodik7.tvquickactions' versionCode='$stock_code' versionName='$stock_version'" <<< "$badging"; then
    red_log "[-] Expected tvQuickActions Pro $stock_version ($stock_code) APK"
    exit 1
fi
get_patches_key "tvquickactions-pro-6zev"
MORPHE_STRICT=1 patch "$app" "6zev" || exit 1
[[ -s "./release/$app-6zev.apk" ]] || exit 1
