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
	detect_version "com.amazon.avod.thirdpartyclient" || exit 1
	[[ -n "$version" ]] || { red_log "[-] No compatible Prime Video version in patch bundle"; exit 1; }
	get_apk "com.amazon.avod.thirdpartyclient" "prime-video-arm64-v8a" "apk" "arm64-v8a" "nodpi" "Android 9.0+" || exit 1
	# Full version names identify a variant, not just its release page.
	if [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
		verify_stock_apk ./download/prime-video-arm64-v8a.apk com.amazon.avod.thirdpartyclient "$version" arm64-v8a || exit 1
	fi
	patch "prime-video-arm64-v8a" "hoo-dles"
	# Patch Adguard
	get_patches_key "adguard-hoo-dles"
	get_apk "com.adguard.android" "adguard" "apk" || exit 1
	patch "adguard" "hoo-dles"
}
2() {
	hoo-dles_dl
	# Patch Duolingo
	get_patches_key "duolingo-hoo-dles"
	near_version="1"
	get_apk "com.duolingo" "duolingo" "bundle" "universal" "120-640dpi"
	patch "duolingo" "hoo-dles"
	# Patch Proton VPN
	get_patches_key "Proton-VPN-hoo-dles"
	get_apk "ch.protonvpn.android" "protonvpn" "bundle" "universal" "120-640dpi" "Android 8.0+" || exit 1
	patch "protonvpn" "hoo-dles"
}
3() {
	hoo-dles_dl
	# Patch Smart Launcher
	get_patches_key "smart-launcher-hoo-dles"
	detect_version "ginlemon.flowerfree" || exit 1
	[[ -n "$version" ]] || { red_log "[-] No compatible Smart Launcher version in patch bundle"; exit 1; }
	get_apk "ginlemon.flowerfree" "smart-launcher" "apk" || exit 1
	verify_stock_apk ./download/smart-launcher.apk ginlemon.flowerfree "$version" || exit 1
	patch "smart-launcher" "hoo-dles"
	# Patch SoundCloud
	get_patches_key "soundcloud-hoo-dles"
	get_apk "com.soundcloud.android" "soundcloud" "bundle" "universal" "nodpi" "Android 12L+" || exit 1
	patch "soundcloud" "hoo-dles"
}
4() {
	hoo-dles_dl
	# Patch Solid Explorer
	get_patches_key "solid-explorer-hoo-dles"
	get_apk "pl.solidexplorer2" "solid-explorer" "bundle" || exit 1
	patch "solid-explorer" "hoo-dles"
	# WPS Office
	get_patches_key "WPS-Office-hoo-dles"
	get_apk "cn.wps.moffice_eng" "wps-office" "apk" || exit 1
	patch "wps-office" "hoo-dles"
}
5() {
	hoo-dles_dl
	# Patch CamScanner
	get_patches_key "camscanner-hoo-dles"
	get_apk "com.intsig.camscanner" "camscanner" "bundle" || exit 1
	patch "camscanner" "hoo-dles"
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
