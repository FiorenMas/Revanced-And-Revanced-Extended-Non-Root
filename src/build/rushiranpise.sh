#!/bin/bash
# rushiranpise build
source ./src/build/utils.sh
# Download requirements
rushiranpise_dl(){
	morphe_requirements "rushiranpise/morphe-patches"
}
1() {
	rushiranpise_dl
	# Patch Waze:
	get_patches_key "waze-rushiranpise"
	get_apk "com.waze" "waze" "bundle" || exit 1
	patch "waze" "rushiranpise"
	# Patch Adguard
	get_patches_key "adguard-rushiranpise"
	get_apk "com.adguard.android" "adguard" "apk" || exit 1
	patch "adguard" "rushiranpise"
}
2() {
	rushiranpise_dl
	# Patch Psiphon
	get_patches_key "psiphon-rushiranpise"
	version="474"
	get_apk "com.psiphon3.subscription" "psiphon" "apk"
	patch "psiphon" "rushiranpise"
	# Patch Proton VPN
	get_patches_key "Proton-VPN-rushiranpise"
	get_apk "ch.protonvpn.android" "protonvpn" "bundle" "universal" "120-640dpi" "Android 8.0+" || exit 1
	patch "protonvpn" "rushiranpise"
}
3() {
	rushiranpise_dl
	# Patch Hola VPN
	#get_patches_key "Hola-VPN-rushiranpise"
	#get_apk_chplay "org.hola.play" "hola-vpn"
	#patch "hola-vpn" "rushiranpise"
	# Patch Windscribe
	get_patches_key "windscribe-rushiranpise"
	get_apk "com.windscribe.vpn" "windscribe" "apk" || exit 1
	patch "windscribe" "rushiranpise"
}
4() {
	rushiranpise_dl
	# Patch Amazon Shopping
	get_patches_key "amazon-shopping-rushiranpise"
	get_apk "com.amazon.mShop.android.shopping" "amazon-shopping" "bundle" || exit 1
	patch "amazon-shopping" "rushiranpise"
	# Patch TeraBox
	#get_patches_key "TeraBox-rushiranpise"
	#get_apk "com.dubox.drive" "terabox" "bundle"
	#patch "terabox" "rushiranpise"
}
5() {
	rushiranpise_dl
	# Patch Adobe Acrobat
	get_patches_key "adobe-acrobat-rushiranpise"
	detect_version "com.adobe.reader"
	local acrobat_version="$version" lookup_version="$version"
	[[ -n "$acrobat_version" ]] || { red_log "[-] No compatible Adobe Acrobat version found"; exit 1; }
	# APKMirror can group a four-component version under its three-component
	# release title. Change only the lookup, not the required APK version.
	if [[ "$acrobat_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
		lookup_version="${acrobat_version%.*}"
	fi
	if ! { APK_MIRROR_LOOKUP_VERSION="$lookup_version" get_apk "com.adobe.reader" "adobe-acrobat" "bundle" "arm64-v8a" &&
		verify_stock_apk ./download/adobe-acrobat.apk com.adobe.reader "$acrobat_version" arm64-v8a; }; then
		[[ "$lookup_version" != "$acrobat_version" ]] || exit 1
		rm -f ./download/adobe-acrobat.{apk,apkm} || exit 1
		get_apk "com.adobe.reader" "adobe-acrobat" "bundle" "arm64-v8a" &&
			verify_stock_apk ./download/adobe-acrobat.apk com.adobe.reader "$acrobat_version" arm64-v8a || exit 1
	fi
	patch "adobe-acrobat" "rushiranpise"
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
