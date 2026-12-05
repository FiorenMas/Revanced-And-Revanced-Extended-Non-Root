#!/bin/bash
# hoo-dles build
source ./src/build/utils.sh
# Download requirements
hoo-dles_dl(){
	morphe_requirements "hoo-dles/morphe-patches"
}
1() {
	hoo-dles_dl
	# Patch Amazon Prime Video:
	# Arm64-v8a
	get_patches_key "prime-video-hoo-dles"
	version="3.0.447"
	get_apk "com.amazon.avod.thirdpartyclient" "prime-video-arm64-v8a" "apk" "arm64-v8a" "nodpi" "Android 9.0+"
	patch "prime-video-arm64-v8a" "hoo-dles"
	# Patch Adguard
	patch_app "adguard-hoo-dles" "hoo-dles" "com.adguard.android" "adguard" "apk"
}
2() {
	hoo-dles_dl
	# Patch Duolingo
	get_patches_key "duolingo-hoo-dles"
	near_version="1"
	get_apk "com.duolingo" "duolingo" "bundle" "universal" "120-640dpi"
	patch "duolingo" "hoo-dles"
	# Patch Proton VPN
	patch_app "Proton-VPN-hoo-dles" "hoo-dles" "ch.protonvpn.android" "protonvpn" "bundle" "universal" "120-640dpi" "Android 8.0+"
}
3() {
	hoo-dles_dl
	# Patch Smart Launcher
	get_patches_key "smart-launcher-hoo-dles"
	version="6.6.build.008"
	get_apk "ginlemon.flowerfree" "smart-launcher" "apk"
	patch "smart-launcher" "hoo-dles"
	# Patch SoundCloud
	patch_app "soundcloud-hoo-dles" "hoo-dles" "com.soundcloud.android" "soundcloud" "bundle" "universal" "nodpi" "Android 12L+"
}
4() {
	hoo-dles_dl
	# Patch Solid Explorer
	patch_app "solid-explorer-hoo-dles" "hoo-dles" "pl.solidexplorer2" "solid-explorer" "bundle"
	# WPS Office
	patch_app "WPS-Office-hoo-dles" "hoo-dles" "cn.wps.moffice_eng" "wps-office" "apk"
}
5() {
	hoo-dles_dl
	# Patch CamScanner
	patch_app "camscanner-hoo-dles" "hoo-dles" "com.intsig.camscanner" "camscanner" "bundle"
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
    4)
        4
        ;;
    5)
        5
        ;;
esac
