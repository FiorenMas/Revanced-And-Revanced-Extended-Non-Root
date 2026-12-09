#!/bin/bash
# Venus build
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "VenusIsJaded/Venus-Patches"
#################################################
# Patch Discord
get_patches_key "discord-venus"
get_apk "com.discord" "discord" "bundle" || exit 1
patch "discord" "venus"
