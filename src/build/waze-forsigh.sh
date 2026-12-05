#!/bin/bash
# Waze build using Forsigh Morphe patches
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "Forsigh/waze-patches"
#################################################
get_patches_key "waze-forsigh"
detect_version "com.waze"
get_apk "com.waze" "waze-arm64-v8a" "bundle" "arm64-v8a" "" "Android 10+"
patch "waze-arm64-v8a" "forsigh"
