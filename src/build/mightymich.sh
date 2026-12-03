#!/bin/bash
# MightyMich build for WhatsApp
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "mich111discord/MightyMichs-Patches"
#################################################
# Patch WhatsApp (Arm64-v8a)
get_patches_key "whatsapp-mightymich"
detect_version "com.whatsapp"
get_apk "com.whatsapp" "whatsapp-arm64-v8a" "bundle"
patch "whatsapp-arm64-v8a" "mightymich"
