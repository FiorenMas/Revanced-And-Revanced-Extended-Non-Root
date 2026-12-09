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
	get_patches_key "brave-browser-bufferk"
	get_apk "com.brave.browser" "brave-browser-arm64-v8a" "bundle" "arm64-v8a" || exit 1
	patch "brave-browser-arm64-v8a" "bufferk"
}
2() {
	bufferk_dl
	# Patch Truecaller:
	# Arm64-v8a
	get_patches_key "truecaller-bufferk"
	get_apk "com.truecaller" "truecaller-arm64-v8a" "bundle" || exit 1
	patch "truecaller-arm64-v8a" "bufferk"
}
3() {
	bufferk_dl
	get_patches_key "medium-bufferk"
	# APKPure carries newer Medium releases that are missing from APKMirror.
	get_apk "com.medium.reader" "medium-arm64-v8a" "bundle" "arm64-v8a" "" "" "apkpure-first" || exit 1
	MORPHE_STRICT=1 patch "medium-arm64-v8a" "bufferk"
}
case "$1" in
    1)
        1
        ;;
    2)
        2
        ;;
    3)
        3
        ;;
esac
