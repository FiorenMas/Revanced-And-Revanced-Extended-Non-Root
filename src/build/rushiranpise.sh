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
	detect_version "com.psiphon3.subscription" || exit 1
	[[ -n "$version" ]] || { red_log "[-] No compatible Psiphon version in patch bundle"; exit 1; }
	get_apk "com.psiphon3.subscription" "psiphon" "apk" || exit 1
	verify_stock_apk ./download/psiphon.apk com.psiphon3.subscription "$version" || exit 1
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
	local acrobat_version="$version"
	if ! get_apk "com.adobe.reader" "adobe-acrobat" "bundle" "arm64-v8a"; then
		# APKMirror may group full version names under a shorter release title.
		version="${acrobat_version%.*}"
		get_apk "com.adobe.reader" "adobe-acrobat" "bundle" "arm64-v8a"
	fi
	version="$acrobat_version"
	patch "adobe-acrobat" "rushiranpise"
}
6() {
	rushiranpise_dl
	# Patch RAR using the supported package/version from the selected bundle.
	get_patches_key "rar-rushiranpise"
	detect_version "com.rarlab.rar" || exit 1
	[[ -n "$version" ]] || { red_log "[-] No compatible RAR version in patch bundle"; exit 1; }
	version_codes=""
	[[ "$version" == "7.23.build134" ]] && version_codes="134"
	get_apk "com.rarlab.rar" "rar" "bundle" "" "" "" "apkmirror" "$version_codes" || exit 1
	verify_stock_apk ./download/rar.apk com.rarlab.rar "$version" || exit 1
	MORPHE_STRICT=1 patch "rar" "rushiranpise"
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
    6)
        6
        ;;
esac
