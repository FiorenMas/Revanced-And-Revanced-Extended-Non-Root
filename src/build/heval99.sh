#!/bin/bash
# heval99 build for Truecaller
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "heval99/Heval-Morphe-Patches"
#################################################
# Patch Truecaller Arm64-v8a
get_patches_key "truecaller-heval99"
detect_version "com.truecaller"
get_apk "com.truecaller" "truecaller-arm64-v8a" "bundle" "arm64-v8a"
patch "truecaller-arm64-v8a" "heval99"
