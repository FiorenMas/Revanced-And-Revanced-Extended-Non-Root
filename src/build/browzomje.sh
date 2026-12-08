#!/bin/bash
# browzomje build
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "browzomje/browzomje-patches"
#################################################
# Patch Pinterest
get_patches_key "pinterest-browzomje"
get_apk "com.pinterest" "pinterest" "apk" || exit 1
patch "pinterest" "browzomje"
