#!/bin/bash
# heval99 build for Truecaller
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
# Use the newest published release, including pre-releases.
patch_tag=$(wget -qO- "https://api.github.com/repos/heval99/Heval-Morphe-Patches/releases" | jq -er 'first(.[] | select(.draft == false)) | .tag_name')
if [ -z "$patch_tag" ] || [ "$patch_tag" == "null" ]; then
	red_log "[-] Could not find a published Heval Morphe Patches release"
	exit 1
fi
dl_gh "Heval-Morphe-Patches" "heval99" "$patch_tag"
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
