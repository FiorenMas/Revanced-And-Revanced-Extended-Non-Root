#!/bin/bash
# badfella build for TickTick
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "XBadFellaX/BadFella-Patches"
#################################################
# Patch TickTick (Arm64-v8a)
get_patches_key "ticktick-badfella"
detect_version "com.ticktick.task"
get_apk "com.ticktick.task" "ticktick-arm64-v8a" "bundle" "arm64-v8a"
patch "ticktick-arm64-v8a" "badfella"
