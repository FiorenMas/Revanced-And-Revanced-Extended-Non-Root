#!/bin/bash
# Morphe build
source ./src/build/utils.sh
# Download requirements (keep release-note experimental versions as preferences)
morphe_dl(){
	PATCH_CHANNEL=beta dl_patch_release "MorpheApp/morphe-patches"
	dl_gh "morphe-desktop" "MorpheApp" "latest"
}
1() {
	morphe_dl
	# Patch YouTube:
	get_patches_key "youtube-morphe"
	prefer_version="$youtube_experimental_support"
	get_apk "com.google.android.youtube" "youtube-beta" "bundle" || exit 1
	patch "youtube-beta" "morphe"
	# Remove unused architectures
	for i in {0..3}; do
		get_patches_key "youtube-morphe"
		split_arch "youtube-beta" "morphe"
	done
	# Patch Youtube Arm64-v8a
	#get_patches_key "youtube-morphe"
	#prefer_version="$youtube_experimental_support"
	#get_apk "com.google.android.youtube" "youtube-beta" "bundle_extract"
	#split_editor "youtube-beta" "youtube-beta-arm64-v8a" "exclude" "split_config.armeabi_v7a split_config.x86 split_config.x86_64"
	#patch "youtube-beta-arm64-v8a" "morphe"
	# Patch Youtube Armeabi-v7a
	#get_patches_key "youtube-morphe"
	#split_editor "youtube-beta" "youtube-beta-armeabi-v7a" "exclude" "split_config.arm64_v8a split_config.x86 split_config.x86_64"
	#patch "youtube-beta-armeabi-v7a" "morphe"
	# Patch Youtube x86
	#get_patches_key "youtube-morphe"
	#split_editor "youtube-beta" "youtube-beta-x86" "exclude" "split_config.arm64_v8a split_config.armeabi_v7a split_config.x86_64"
	#patch "youtube-beta-x86" "morphe"
	# Patch Youtube x86_64
	#get_patches_key "youtube-morphe"
	#split_editor "youtube-beta" "youtube-beta-x86_64" "exclude" "split_config.arm64_v8a split_config.armeabi_v7a split_config.x86"
	#patch "youtube-beta-x86_64" "morphe"
}
2() {
	morphe_dl
	# Patch Reddit:
	get_patches_key "reddit-morphe"
	prefer_version="$reddit_experimental_support"
	get_apk "com.reddit.frontpage" "reddit-beta" "bundle_extract" || exit 1
	split_editor "reddit-beta" "reddit"
	patch "reddit-beta" "morphe"
	# Patch Arm64-v8a:
	split_editor "reddit-beta" "reddit-arm64-v8a-beta" "exclude" "split_config.armeabi_v7a split_config.x86_64 split_config.mdpi split_config.ldpi split_config.hdpi split_config.xhdpi split_config.xxhdpi split_config.tvdpi"
	get_patches_key "reddit-morphe"
	patch "reddit-arm64-v8a-beta" "morphe"
}
3() {
	morphe_dl
	# Patch YouTube Music:
	# Arm64-v8a
	get_patches_key "youtube-music-morphe"
	#prefer_version="9.18.50"
	prefer_version="$youtube_music_experimental_support"
	get_apk "com.google.android.apps.youtube.music" "youtube-music-beta-arm64-v8a" "apk" "arm64-v8a" || exit 1
	patch "youtube-music-beta-arm64-v8a" "morphe"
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
