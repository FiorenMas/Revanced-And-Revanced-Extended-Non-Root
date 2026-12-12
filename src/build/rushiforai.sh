#!/bin/bash

source ./src/build/utils.sh
morphe_requirements "rushiforai/morphe-patches"
get_patches_key "flightradar24-rushiforai"
get_apk "com.flightradar24free" "flightradar24-arm64-v8a" "bundle" "arm64-v8a" || exit 1
patch "flightradar24-arm64-v8a" "rushiforai"
