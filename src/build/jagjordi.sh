#!/bin/bash
# jagjordi build for Flightradar24
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "morphe-patches" "jagjordi" "latest"
#################################################
# Patch Flightradar24 (Arm64-v8a)
get_patches_key "flightradar24-jagjordi"
detect_version "com.flightradar24free"
get_apk "com.flightradar24free" "flightradar24-arm64-v8a" "bundle" "arm64-v8a" || exit 1
patch "flightradar24-arm64-v8a" "jagjordi"
