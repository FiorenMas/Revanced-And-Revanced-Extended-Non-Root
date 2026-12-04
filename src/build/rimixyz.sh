#!/bin/bash
# rimixyz build for 17TRACK
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "rimixyz/morphe-patches"
#################################################
get_patches_key "17track-rimixyz"
detect_version "yqtrack.app"
if [[ -z "$version" ]]; then
    red_log "[-] No compatible version found for yqtrack.app"
    exit 1
fi
get_apk "yqtrack.app" "17track" "bundle" || exit 1
patch "17track" "rimixyz"
