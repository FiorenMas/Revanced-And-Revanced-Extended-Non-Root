#!/bin/bash
# browzomje build
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "browzomje/browzomje-patches"
#################################################
# Patch Pinterest
patch_app "pinterest-browzomje" "browzomje" "com.pinterest" "pinterest" "apk"
