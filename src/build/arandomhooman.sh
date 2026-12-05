#!/bin/bash
# hoo-dles build
source ./src/build/utils.sh
# Download requirements
arandomhooman_dl(){
	morphe_requirements "arandomhooman/hoomans-morphe-patches"
}
1() {
	arandomhooman_dl
	# Patch Twitch
	patch_app "twitch-arandomhooman" "arandomhooman" "tv.twitch.android.app" "twitch" "bundle"
	# Patch Tumblr
	patch_app "tumblr-arandomhooman" "arandomhooman" "com.tumblr" "tumblr" "bundle"
}
2() {
	arandomhooman_dl
	# Battery Guru
	patch_app "battery-guru-arandomhooman" "arandomhooman" "com.paget96.batteryguru" "battery-guru" "apk"
}
case "$1" in
    1)
        1
        ;;
    2)
        2
        ;;
esac
