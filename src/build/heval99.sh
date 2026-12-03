#!/bin/bash
# heval99 builds for Truecaller and Shazam
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "Heval-Morphe-Patches" "heval99" "latest"
#################################################
case "${1:-truecaller}" in
	truecaller)
		get_patches_key "truecaller-heval99"
		detect_version "com.truecaller"
		get_apk "com.truecaller" "truecaller-arm64-v8a" "bundle" "arm64-v8a" || exit 1
		patch "truecaller-arm64-v8a" "heval99"
		;;
	shazam)
		get_patches_key "shazam-heval99"
		detect_version "com.shazam.android"
		get_apk "com.shazam.android" "shazam-arm64-v8a" "bundle" "arm64-v8a" || exit 1
		patch "shazam-arm64-v8a" "heval99"
		;;
	*)
		red_log "[-] Unknown heval99 build: $1"
		exit 1
		;;
esac
