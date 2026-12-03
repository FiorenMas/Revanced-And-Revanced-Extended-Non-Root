#!/bin/bash
# hxreborn build for AliExpress
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "hxreborn/morphe-patches"
#################################################
# Patch AliExpress (ARM64-v8a + ARMv7a)
get_patches_key "aliexpress-hxreborn"
detect_version "com.alibaba.aliexpresshd"
get_apk "com.alibaba.aliexpresshd" "aliexpress" "apk" "" "nodpi"
patch "aliexpress" "hxreborn"
