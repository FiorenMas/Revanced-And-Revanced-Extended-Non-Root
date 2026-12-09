#!/bin/bash
# Threads using SysAdminDoc/HushThreads.
source ./src/build/utils.sh
morphe_requirements "SysAdminDoc/HushThreads"
get_patches_key "threads-hushthreads"
get_apk "com.instagram.barcelona" "threads-arm64-v8a" "bundle" "arm64-v8a" "480dpi" || exit 1
MORPHE_STRICT=1 patch "threads-arm64-v8a" "hushthreads"
