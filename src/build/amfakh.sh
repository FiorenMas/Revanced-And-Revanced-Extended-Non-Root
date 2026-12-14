#!/bin/bash
# amfakh build for Smart Life
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "amfakh/fakh-patches"
#################################################
# Patch Smart Life (ARM64-v8a + ARMv7a)
get_patches_key "smart-life-amfakh"
get_apk "com.tuya.smartlife" "smart-life" "bundle" "" "" "" "apkpure-first" || exit 1
patch "smart-life" "amfakh"
