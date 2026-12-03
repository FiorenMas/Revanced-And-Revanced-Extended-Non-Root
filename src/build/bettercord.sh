#!/bin/bash
# Bettercord build
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_patch_release "Kevz-ozz/Bettercord-Patches"
#################################################
# Patch Discord
get_patches_key "discord-bettercord"
detect_version_morphe "com.discord"
get_apk "com.discord" "discord" "bundle"
patch "discord" "bettercord"
