#!/bin/bash
# amfakh build for Smart Life
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "fakh-patches" "amfakh" "latest"
#################################################
# Patch Smart Life (ARM64-v8a + ARMv7a)
get_patches_key "smart-life-amfakh"
detect_version "com.tuya.smartlife"
# APKMirror release URLs use the version name, without the build code.
version=${version%%-*}
get_apk "com.tuya.smartlife" "smart-life" "bundle" || exit 1
patch "smart-life" "amfakh"
