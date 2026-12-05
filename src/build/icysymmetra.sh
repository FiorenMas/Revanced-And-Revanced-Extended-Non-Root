#!/bin/bash
# icysymmetra build for Tiktok
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "icysymmetra/tiktok-patches-for-morphe"
#################################################
# Patch Tiktok:
patch_app "tiktok-icysymmetra" "icysymmetra" "com.zhiliaoapp.musically" "tiktok" "apk" "arm64-v8a + armeabi-v7a" "nodpi"
