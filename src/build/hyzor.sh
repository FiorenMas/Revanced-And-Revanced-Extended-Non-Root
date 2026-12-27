#!/bin/bash
# hyzor builds for Nova Launcher and Trakt
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "hyzor/hyzor-morphe-patches"
#################################################
case "${1:-nova-launcher}" in
    nova-launcher)
        get_patches_key "nova-launcher-hyzor"
        get_apkpure "com.teslacoilsw.launcher" "nova-launcher" "apk" || exit 1
        patch "nova-launcher" "hyzor"
        ;;
    trakt)
        get_patches_key "trakt-hyzor"
        get_apk "tv.trakt.trakt" "trakt-arm64-v8a" "bundle" "arm64-v8a"
        patch "trakt-arm64-v8a" "hyzor"
        ;;
    *)
        red_log "[-] Unknown build: $1"
        exit 1
        ;;
esac
