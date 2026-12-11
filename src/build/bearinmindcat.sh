#!/bin/bash

source ./src/build/utils.sh
morphe_requirements "bearinmindcat/morphe-patches"
get_patches_key "gmail-bearinmindcat"
get_apk "com.google.android.gm" "gmail" "bundle" "universal" "160-640dpi" "7.0" || exit 1
patch "gmail" "bearinmindcat"
