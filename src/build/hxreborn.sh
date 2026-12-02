#!/bin/bash
# hxreborn build for AliExpress
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "morphe-patches" "hxreborn" "latest"
#################################################
# Patch AliExpress (ARM64-v8a + ARMv7a)
get_patches_key "aliexpress-hxreborn"
detect_version "com.alibaba.aliexpresshd"
if [ -z "$version" ]; then
	red_log "[-] Could not detect a compatible AliExpress version"
	exit 1
fi
get_apk "com.alibaba.aliexpresshd" "aliexpress" "apk" "" "nodpi" || exit 1
patch "aliexpress" "hxreborn"
test -s ./release/aliexpress-hxreborn.apk
