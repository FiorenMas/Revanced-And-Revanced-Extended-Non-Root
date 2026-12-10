#!/bin/bash
# MightyMich build for WhatsApp
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "mich111discord/MightyMichs-Patches"
#################################################
# Patch WhatsApp (Arm64-v8a)
get_patches_key "whatsapp-mightymich"
get_apk "com.whatsapp" "whatsapp-arm64-v8a" "bundle" || exit 1
MORPHE_STRICT=1 patch "whatsapp-arm64-v8a" "mightymich"
