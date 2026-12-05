#!/bin/bash
# hyzor builds for Nova Launcher and Trakt
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "hyzor/hyzor-morphe-patches"
#################################################
case "${1:-nova-launcher}" in
    nova-launcher)
        get_patches_key "nova-launcher-hyzor"
        # Nova Launcher lists compatible versions as "<build code> (<version name>)",
        # for example "90200 (9.0.2)". Convert the newest one to "<build code>-<version name>"
        # so the APKMirror slug (nova-launcher-home-screen-90200-9-0-2-release) can be built.
        patch_list=$(java -jar morphe-desktop-*.jar list-patches --with-packages --with-versions --patches *.mpp) || exit 1
        version=$(awk -v pkg="com.teslacoilsw.launcher" '
            /^Index:/ { if (printing) exit; found = 0 }
            /Package name: / { if (printing && $3 != pkg) exit; if ($3 == pkg) found = 1 }
            /Compatible versions:/ { if (found) printing = 1; next }
            printing && $1 ~ /^[0-9]+$/ && $2 ~ /^\([0-9]+(\.[0-9]+)+\)$/ { v = $2; gsub(/[()]/, "", v); print $1 "-" v }
        ' <<< "$patch_list" | sort -V | tail -n1)
        if [[ -z "$version" ]]; then
            red_log "[-] No compatible version found for com.teslacoilsw.launcher"
            exit 1
        fi
        get_apk "com.teslacoilsw.launcher" "nova-launcher" "apk" || exit 1
        patch "nova-launcher" "hyzor"
        ;;
    trakt)
        get_patches_key "trakt-hyzor"
        detect_version "tv.trakt.trakt"
        get_apk "tv.trakt.trakt" "trakt-arm64-v8a" "bundle" "arm64-v8a"
        patch "trakt-arm64-v8a" "hyzor"
        ;;
    *)
        red_log "[-] Unknown build: $1"
        exit 1
        ;;
esac
