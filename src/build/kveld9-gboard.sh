#!/bin/bash

source ./src/build/utils.sh
morphe_requirements "https://git.kvkdns.org/kveld9/kveld-morphe-patches"
get_patches_key "gboard-lite-kveld9"

version="18.8.3.1022711984-lite_beta-arm64-v8a"
get_apk "com.google.android.inputmethod.latin" "gboard-lite-arm64-v8a" "apk" "arm64-v8a" "" "8.1" "apkmirror" "lite_beta" || exit 1
patch "gboard-lite-arm64-v8a" "kveld9"

version="18.8.3.1022711984-lite_beta-armeabi-v7a"
get_apk "com.google.android.inputmethod.latin" "gboard-lite-armeabi-v7a" "apk" "armeabi-v7a" "" "8.1" "apkmirror" "lite_beta" || exit 1
patch "gboard-lite-armeabi-v7a" "kveld9"
