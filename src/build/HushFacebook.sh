#!/bin/bash
# BiliRoamingM build for chinese only
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "SysAdminDoc/Hushfacebook"
#################################################
# Patch Facebook:
get_patches_key "HushFacebook"
get_apk "com.facebook.katana" "facebook-arm64-v8a" "bundle" "arm64-v8a" "480dpi" "Android 11+" || exit 1
patch "facebook-arm64-v8a" "hushfacebook"
