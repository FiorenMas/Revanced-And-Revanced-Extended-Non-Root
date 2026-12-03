#!/bin/bash
# MightyMich build for WhatsApp
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "MightyMichs-Patches" "mich111discord" "latest"
#################################################
# Patch WhatsApp (Arm64-v8a)
get_patches_key "whatsapp-mightymich"
detect_version "com.whatsapp"
if [ -z "$version" ]; then
	red_log "[-] Cannot detect a compatible WhatsApp version"
	exit 1
fi
get_apk "com.whatsapp" "whatsapp-arm64-v8a" "bundle" "arm64-v8a" || exit 1
patch "whatsapp-arm64-v8a" "mightymich"
if [ ! -s ./release/whatsapp-arm64-v8a-mightymich.apk ]; then
	red_log "[-] MightyMich WhatsApp APK was not generated"
	exit 1
fi
