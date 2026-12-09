#!/bin/bash
# Android Auto build using Gearhead Morphe patches
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "ccloud-admin/gearhead-patches"
#################################################
get_patches_key "android-auto-gearhead"
get_apk "com.google.android.projection.gearhead" "android-auto-arm64-v8a" "bundle" "arm64-v8a" "" "Android 10+" || exit 1
patch "android-auto-arm64-v8a" "gearhead"
