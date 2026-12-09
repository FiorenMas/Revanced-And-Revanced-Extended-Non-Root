#!/bin/bash
# docbt build for Google News
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "docbt/patched-up"
#################################################
# Patch Google News Arm64-v8a
get_patches_key "google-news-docbt"
get_apk "com.google.android.apps.magazines" "googlenews" "apk" || exit 1
patch "googlenews" "docbt"
