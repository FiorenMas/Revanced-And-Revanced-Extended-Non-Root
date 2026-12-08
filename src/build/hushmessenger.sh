#!/bin/bash
# Messenger using SysAdminDoc/HushMessenger.
source ./src/build/utils.sh
morphe_requirements "SysAdminDoc/HushMessenger"
get_patches_key "messenger-hushmessenger"
get_apk "com.facebook.orca" "messenger-arm64-v8a" "apk" "arm64-v8a" "nodpi" || exit 1
MORPHE_STRICT=1 patch "messenger-arm64-v8a" "hushmessenger"
