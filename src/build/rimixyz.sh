#!/bin/bash
# rimixyz build for 17TRACK
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "rimixyz/morphe-patches"
#################################################
get_patches_key "17track-rimixyz"
if ! versions=$(list_versions_morphe "yqtrack.app") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible version found for yqtrack.app"
    exit 1
fi

# Try all advertised versions first, newest first.
# 3.1.6896.1 is not listed on APKMirror; 3.1.6896 is a separate,
# unconfirmed compatibility candidate, not an alias for the same APK.
downloaded=false
while IFS= read -r version; do
    rm -f ./download/17track.{apk,apkm} || exit 1
    if get_apk "yqtrack.app" "17track" "bundle" && [[ -s ./download/17track.apk ]]; then
        downloaded=true
        break
    fi
    yellow_log "[!] 17TRACK $version unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

# Keep this fallback specific to the known version mismatch. Do not use an
# arbitrary older APK or apply it to future unrelated patch versions.
if [[ "$downloaded" == false ]] && grep -Fxq '3.1.6896.1' <<< "$versions" && ! grep -Fxq '3.1.6896' <<< "$versions"; then
    yellow_log "[!] Trying APKMirror 3.1.6896 (compatibility not confirmed)"
    version=3.1.6896
    rm -f ./download/17track.{apk,apkm} || exit 1
    if get_apk "yqtrack.app" "17track" "bundle" && [[ -s ./download/17track.apk ]] &&
        printf '%s  %s\n' 'a1e8f14cf94e11b2ff4a46e26acdb92fd767473f4518d52d84072c1d71f3fb08' './download/17track.apkm' | sha256sum --check; then
        downloaded=true
    fi
fi

if [[ "$downloaded" == false ]]; then
    red_log "[-] No compatible 17TRACK APK or verified fallback available on APKMirror"
    exit 1
fi

# The shared Morphe command already uses --force. For this target, abort
# on any patch error instead of continuing with a partially patched APK.
MORPHE_STRICT=1 patch "17track" "rimixyz" || exit 1
[[ -s "./release/17track$patch_suffix-rimixyz.apk" ]] || {
    red_log "[-] 17TRACK patch produced no APK"
    exit 1
}
