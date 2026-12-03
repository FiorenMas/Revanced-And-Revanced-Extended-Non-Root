#!/bin/bash
# Bettercord build
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "Bettercord-Patches" "Kevz-ozz" "latest"
#################################################
# Patch Discord
get_patches_key "discord-bettercord"
detect_version_morphe "com.discord"
if [ -z "$version" ]; then
	red_log "[-] No compatible Discord version found in Bettercord patches"
	exit 1
fi
get_apk "com.discord" "discord" "bundle" || exit 1
patch "discord" "bettercord"
if [ ! -s ./release/discord-bettercord.apk ]; then
	red_log "[-] Bettercord APK was not generated"
	exit 1
fi
