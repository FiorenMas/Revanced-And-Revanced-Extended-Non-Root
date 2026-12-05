#!/bin/bash
# docbt build for Google News
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "docbt/patched-up"
#################################################
# Patch Google News Arm64-v8a
patch_app "google-news-docbt" "docbt" "com.google.android.apps.magazines" "googlenews" "apk"
