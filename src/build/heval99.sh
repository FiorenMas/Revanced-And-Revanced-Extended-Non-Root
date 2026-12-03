#!/bin/bash
# heval99 builds for Truecaller and FX File Explorer
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "Heval-Morphe-Patches" "heval99" "latest"
#################################################
case "${1:-truecaller}" in
	truecaller)
		# Patch Truecaller Arm64-v8a
		get_patches_key "truecaller-heval99"
		detect_version "com.truecaller"
		get_apk "com.truecaller" "truecaller-arm64-v8a" "bundle" "arm64-v8a" || exit 1
		patch "truecaller-arm64-v8a" "heval99"
		;;
	fx-file-explorer)
		# Patch FX File Explorer (Universal)
		get_patches_key "fx-file-explorer-heval99"
		detect_version "nextapp.fx"
		get_apk "nextapp.fx" "fx-file-explorer" "apk" || exit 1
		patch "fx-file-explorer" "heval99"
		;;
	*)
		red_log "[-] Unknown heval99 app: $1"
		exit 1
		;;
esac
