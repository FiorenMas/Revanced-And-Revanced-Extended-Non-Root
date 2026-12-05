#!/bin/bash
# tvQuickActions Free only; never download or rename the Pro APK.
set -o pipefail
source src/etc/patch-release.sh
source src/etc/6zev-compatibility.sh
release=$(patch_release "$TVQA_REPO" stable) || exit 1
tag=$(jq -er '.tag_name' <<< "$release") || exit 1
asset=$(tvqa_compatible_asset "$release") || {
    echo '6zev no longer declares support for the selected Free package/version.' >&2
    exit 1
}
source ./src/build/utils.sh
dl_gh "morphe-desktop" "MorpheApp" "latest"
gh release download "$tag" --repo "$TVQA_REPO" --pattern "$asset" --clobber || exit 1
app=tvquickactions-free-arm64-v8a
# APKPure's latest listed XAPK is 3.5.3-free. Pin the published archive hash.
version=''
lock_version=1
unset prefer_version
get_apkpure "$TVQA_PACKAGE" "$app" bundle || exit 1
printf '%s  %s\n' b015beb1607d5a45470d19031abcb8a6e079672b17182425fa21e4af110a3bcb "./download/$app.xapk" | sha256sum -c - || exit 1
# GitHub-hosted Android SDK build-tools may not be on PATH.
aapt=$(command -v aapt || true)
if [[ -z "$aapt" && -n ${ANDROID_HOME:-} ]]; then
    aapt=$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n1)
fi
[[ -x "$aapt" ]] || { echo 'Android SDK aapt is required.' >&2; exit 1; }
badging=$("$aapt" dump badging "./download/$app.apk") || exit 1
if ! grep -F "package: name='$TVQA_PACKAGE'" <<< "$badging" | grep -F "versionName='$TVQA_VERSION'" ||
   ! grep -E "^native-code:.*'arm64-v8a'" <<< "$badging"; then
    echo 'Unexpected stock package, version or ABI.' >&2
    exit 1
fi
get_patches_key "tvquickactions-6zev"
MORPHE_STRICT=1 MORPHE_FORCE=0 patch "$app" 6zev || exit 1
out="./release/$app-6zev.apk"
[[ -s "$out" ]] || exit 1
badging=$("$aapt" dump badging "$out") || exit 1
grep -F "package: name='$TVQA_PACKAGE'" <<< "$badging" | grep -F "versionName='$TVQA_VERSION'" || exit 1
grep -E "^native-code:.*'arm64-v8a'" <<< "$badging" || exit 1
