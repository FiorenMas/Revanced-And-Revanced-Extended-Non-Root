#!/bin/bash
# Android Auto build using Gearhead Morphe patches
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "ccloud-admin/gearhead-patches"
#################################################
patch_app "android-auto-gearhead" "gearhead" "com.google.android.projection.gearhead" "android-auto-arm64-v8a" "bundle" "arm64-v8a" "" "Android 10+"
