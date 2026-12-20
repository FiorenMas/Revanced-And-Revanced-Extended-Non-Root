#!/bin/bash
# DeRevanced build
source ./src/build/utils.sh
# Download requirements
derevanced_dl(){
	morphe_requirements "RookieEnough/De-Vanced"
}
# Meta publishes multiple APK builds with the same version name. Use the
# selected release's ARM64 build codes, not the first APKMirror variant.
derevanced_meta_apk() {
	local pkg="$1" app="$2" type="$3" minver="$4" metadata="$5"
	local codes aapt badging
	detect_version "$pkg" || return 1
	codes=$(jq -er --arg pkg "$pkg" --arg version "$version" '
		[.patches[] | select(.default == true) | .compatiblePackages[]?
		 | select(.packageName == $pkg) | .targets[]?
		 | select(.version == $version and .isExperimental != true)
		 | .versionCodes.ARM64_V8A | select(type == "number" and . > 0)]
		 | unique | map(tostring) | select(length > 0) | join("|")
	' <<< "$metadata") || {
		red_log "[-] No compatible ARM64 build code for $pkg $version in $patch_release_tag"
		return 1
	}
	get_apk "$pkg" "$app" "$type" "arm64-v8a" "" "$minver" "apkmirror" "$codes" || return 1
	# Validate the actual APK (including a merged bundle), not just the listing.
	aapt=$(find "${ANDROID_HOME:?Android SDK required}/build-tools" -type f -name aapt | sort -V | tail -n1)
	if [[ ! -x "$aapt" ]] || ! badging=$("$aapt" dump badging "./download/$app.apk") ||
		! grep -Eq "^package: .*versionCode='($codes)'" <<< "$badging" ||
		! verify_stock_apk "./download/$app.apk" "$pkg" "$version" arm64-v8a; then
		red_log "[-] Downloaded $app is not a compatible $patch_release_tag ARM64 build ($codes)"
		return 1
	fi
}
1() {
	derevanced_dl
	# Patch Google photos:
	# Arm64-v8a
	get_patches_key "gg-photos-derevanced"
	get_apk "com.google.android.apps.photos" "gg-photos-arm64-v8a" "apk" || exit 1
	patch "gg-photos-arm64-v8a" "derevanced"
}
2() {
	derevanced_dl
	local metadata
	metadata=$(gh api -H 'Accept: application/vnd.github.raw+json' \
		"repos/RookieEnough/De-Vanced/contents/patches-list.json?ref=$patch_release_tag") || exit 1
	jq -e --arg tag "${patch_release_tag#v}" '.version == $tag and (.patches | type == "array")' <<< "$metadata" || exit 1
	# Patch Messenger:
	# Arm64-v8a
	get_patches_key "messenger-derevanced"
	derevanced_meta_apk "com.facebook.orca" "messenger-arm64-v8a" "apk" "" "$metadata" || exit 1
	patch "messenger-arm64-v8a" "derevanced"
	# Patch Facebook:
	# Arm64-v8a
	get_patches_key "facebook-derevanced"
	derevanced_meta_apk "com.facebook.katana" "facebook-arm64-v8a" "bundle" "Android 11+" "$metadata" || exit 1
	patch "facebook-arm64-v8a" "derevanced"
}
3() {
	derevanced_dl
	# Patch Pixiv:
	get_patches_key "pixiv-derevanced"
	get_apk "jp.pxv.android" "pixiv" "apk" || exit 1
	patch "pixiv" "derevanced"
}
6() {
	derevanced_dl
	# Patch Photomath
	get_patches_key "Photomath-derevanced"
	get_apk "com.microblink.photomath" "photomath" "bundle_extract"
	split_editor "photomath" "photomath"
	patch "photomath" "derevanced"
	# Patch Strava:
	#get_patches_key "strava-derevanced"
	#get_apk_chplay "com.strava" "strava-arm64-v8a"
	#patch "strava-arm64-v8a" "derevanced"
}
8() {
	derevanced_dl
	# Patch Viber
	get_patches_key "Viber-derevanced"
	get_apk "com.viber.voip" "viber" "apk" || exit 1
	patch "viber" "derevanced"
}
9() {
	derevanced_dl
	# Google Recorder
	get_patches_key "google-recorder-derevanced"
	get_apk "com.google.android.apps.recordero" "google-recorder" "bundle" || exit 1
	patch "google-recorder" "derevanced"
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
    6)
        6
        ;;
    8)
        8
        ;;
    9)
        9
        ;;
esac
