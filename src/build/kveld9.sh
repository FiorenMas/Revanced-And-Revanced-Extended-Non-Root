#!/bin/bash
# Moovit uses the stable Codeberg release for manual and scheduled builds.
source ./src/build/utils.sh
morphe_requirements "https://codeberg.org/kveld9/kveld-extra-morphe-patches"
get_patches_key "moovit-kveld9"
get_apk "com.tranzmate" "moovit" "bundle" "universal" "160-640dpi" "7.0" || exit 1
patch "moovit" "kveld9"
