#!/bin/bash
# heval99 build for Truecaller
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "Heval-Morphe-Patches" "heval99" "latest"
#################################################
# Patch Truecaller Arm64-v8a
get_patches_key "truecaller-heval99"
detect_version "com.truecaller"
if [ -z "$version" ]; then
	red_log "[-] Could not detect a compatible Truecaller version"
	exit 1
fi
get_apk "com.truecaller" "truecaller-arm64-v8a" "bundle" "arm64-v8a" || exit 1
patch "truecaller-arm64-v8a" "heval99"
test -s ./release/truecaller-arm64-v8a-heval99.apk
