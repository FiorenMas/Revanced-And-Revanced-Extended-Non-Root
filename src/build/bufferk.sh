#!/bin/bash
# hoo-dles build
source ./src/build/utils.sh
# Download requirements
bufferk_dl(){
	morphe_requirements "bufferk/morphe-patches"
}
1() {
	bufferk_dl
	# Patch Brave Browser
	#Arm64-v8a
	patch_app "brave-browser-bufferk" "bufferk" "com.brave.browser" "brave-browser-arm64-v8a" "bundle" "arm64-v8a"
}
2() {
	bufferk_dl
	# Patch Truecaller:
	# Arm64-v8a
	patch_app "truecaller-bufferk" "bufferk" "com.truecaller" "truecaller-arm64-v8a" "bundle"
	# Patch Medium
	#get_patches_key "medium-bufferk"
	#near_version="1"
	#get_apk "com.medium.reader" "medium" "apk"
	#patch "medium" "bufferk"
}
case "$1" in
    1)
        1
        ;;
    2)
        2
        ;;
esac
