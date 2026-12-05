#!/bin/bash
# Venus build
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "VenusIsJaded/Venus-Patches"
#################################################
# Patch Discord
patch_app "discord-venus" "venus" "com.discord" "discord" "bundle"
