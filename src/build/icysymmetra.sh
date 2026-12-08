#!/bin/bash
# icysymmetra build for Tiktok
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "icysymmetra/tiktok-patches-for-morphe"
#################################################
# Patch Tiktok:
get_patches_key "tiktok-icysymmetra"
get_apk "com.zhiliaoapp.musically" "tiktok" "apk" "arm64-v8a + armeabi-v7a" "nodpi" || exit 1
patch "tiktok" "icysymmetra"
