#!/bin/bash
# Venus build
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "VenusIsJaded/Venus-Patches"
#################################################
# Patch Discord
get_patches_key "discord-venus"
get_apk "com.discord" "discord" "bundle"
patch "discord" "venus"
