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
get_apk "com.whatsapp" "whatsapp-arm64-v8a" "bundle" "arm64-v8a" "120-480dpi"
patch "whatsapp-arm64-v8a" "mightymich"
