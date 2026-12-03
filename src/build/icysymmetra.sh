#!/bin/bash
# icysymmetra build for Tiktok
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "icysymmetra/tiktok-patches-for-morphe"
#################################################
# Patch Tiktok:
get_patches_key "tiktok-icysymmetra"
get_apk "com.zhiliaoapp.musically" "tiktok" "apk" "arm64-v8a + armeabi-v7a" "nodpi"
patch "tiktok" "icysymmetra"
