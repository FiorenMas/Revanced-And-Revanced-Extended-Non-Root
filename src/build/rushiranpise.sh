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
	patch_app "waze-rushiranpise" "rushiranpise" "com.waze" "waze" "bundle"
	# Patch Adguard
	patch_app "adguard-rushiranpise" "rushiranpise" "com.adguard.android" "adguard" "apk"
}
2() {
	rushiranpise_dl
	# Patch Psiphon
	get_patches_key "psiphon-rushiranpise"
	version="474"
	get_apk "com.psiphon3.subscription" "psiphon" "apk"
	patch "psiphon" "rushiranpise"
	# Patch Proton VPN
	patch_app "Proton-VPN-rushiranpise" "rushiranpise" "ch.protonvpn.android" "protonvpn" "bundle" "universal" "120-640dpi" "Android 8.0+"
}
3() {
	rushiranpise_dl
	# Patch Hola VPN
	#get_patches_key "Hola-VPN-rushiranpise"
	#get_apk_chplay "org.hola.play" "hola-vpn"
	#patch "hola-vpn" "rushiranpise"
	# Patch Windscribe
	patch_app "windscribe-rushiranpise" "rushiranpise" "com.windscribe.vpn" "windscribe" "apk"
}
4() {
	rushiranpise_dl
	# Patch Amazon Shopping
	patch_app "amazon-shopping-rushiranpise" "rushiranpise" "com.amazon.mShop.android.shopping" "amazon-shopping" "bundle"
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
	local acrobat_version="$version"
	if ! get_apk "com.adobe.reader" "adobe-acrobat" "bundle" "arm64-v8a"; then
		# APKMirror may group full version names under a shorter release title.
		version="${acrobat_version%.*}"
		get_apk "com.adobe.reader" "adobe-acrobat" "bundle" "arm64-v8a"
	fi
	version="$acrobat_version"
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
