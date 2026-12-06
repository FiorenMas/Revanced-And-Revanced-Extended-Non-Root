#!/bin/bash
# tvQuickActions Pro: use the developer-hosted standalone APK, not the Free app.
source ./src/build/utils.sh
morphe_requirements "6zev/morphe-patches"

# The patch author documents 3.8.0 (427); do not fall back to a different APK.
app=tvquickactions-pro
apk="./download/$app.apk"
wget -nv --https-only --timeout=30 --tries=3 -O "$apk" \
    'https://tvdevinfo.com/tvQuickActions_Pro_v3.8.0_427.apk' || exit 1

# GitHub's Ubuntu runner includes Android SDK build tools. Verify the actual
# manifest before patching; a download filename alone cannot identify Pro.
aapt=$(find "${ANDROID_HOME:?Android SDK required}/build-tools" -type f -name aapt | sort -V | tail -n1)
if [[ -z "$aapt" ]] || ! badging=$("$aapt" dump badging "$apk") ||
    ! grep -Fq "package: name='dev.vodik7.tvquickactions' versionCode='427' versionName='3.8.0'" <<< "$badging"; then
    red_log "[-] Expected tvQuickActions Pro 3.8.0 (427) APK"
    exit 1
fi
get_patches_key "tvquickactions-pro-6zev"
MORPHE_STRICT=1 patch "$app" "6zev" || exit 1
[[ -s "./release/$app-6zev.apk" ]] || exit 1
