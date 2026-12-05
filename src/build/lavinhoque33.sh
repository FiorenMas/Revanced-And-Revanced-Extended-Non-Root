#!/bin/bash
# RVX lavinhoque33 build
source ./src/build/utils.sh
# Download requirements
lavinhoque33_dl(){
	dl_patch_release "lavinhoque33/revanced-patches"
	dl_gh "morphe-desktop" "MorpheApp" "latest"
}
1() {
	lavinhoque33_dl
	# Patch YouTube:
	patch_app "youtube-lavinhoque33" "lavinhoque33" "com.google.android.youtube" "youtube" "apk"
	# Remove unused architectures
	for i in {0..3}; do
		get_patches_key "youtube-lavinhoque33"
		split_arch "youtube" "lavinhoque33"
	done
}
2() {
	lavinhoque33_dl
	# Patch YouTube Music (Arm64-v8a):
	patch_app "youtube-music-lavinhoque33" "lavinhoque33" "com.google.android.apps.youtube.music" "youtube-music-arm64-v8a" "apk" "arm64-v8a"
}
case "$1" in
    1)
        1
        ;;
    2)
        2
        ;;
esac
