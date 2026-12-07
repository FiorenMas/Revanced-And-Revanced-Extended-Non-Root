#!/bin/bash
# Reseam build
source ./src/build/utils.sh
# Download requirements
Reseam_dl(){
	dl_patch_release "Reseam/patches"
	dl_gh "reseam" "Reseam" "latest"
}
1() {
	Reseam_dl
	# Patch YouTube:
	patch_app "youtube-reseam" "reseam" "com.google.android.youtube" "youtube" "apk"
	# Remove unused architectures
	for i in {0..3}; do
		split_arch "youtube" "reseam"
	done
	# Patch YouTube Music:
	# Arm64-v8a
	patch_app "youtube-music-reseam" "reseam" "com.google.android.apps.youtube.music" "youtube-music-arm64-v8a" "apk" "arm64-v8a"
}
2() {
	Reseam_dl
	# Patch Reddit:
	get_patches_key "reddit-reseam"
	get_apk "com.reddit.frontpage" "reddit" "bundle_extract"
	split_editor "reddit" "reddit"
	patch "reddit" "reseam"
	# Patch Reddit Arm64-v8a:
	get_patches_key "reddit-reseam"
	split_editor "reddit" "reddit-arm64-v8a" "exclude" "split_config.armeabi_v7a split_config.x86_64 split_config.mdpi split_config.ldpi split_config.hdpi split_config.xhdpi split_config.xxhdpi split_config.tvdpi"
	patch "reddit-arm64-v8a" "reseam"
	# Patch Twitter:
	patch_app "twitter-reseam" "reseam" "com.twitter.android" "twitter" "bundle"
}
3() {
	Reseam_dl
	# Patch TikTok:
	patch_app "tiktok-reseam" "reseam" "com.zhiliaoapp.musically" "tiktok" "apk" "arm64-v8a + armeabi-v7a" "nodpi"
	# Patch Instagram:
	# Arm64-v8a
	patch_app "instagram-reseam" "reseam" "com.instagram.android" "instagram-arm64-v8a" "bundle" "arm64-v8a" "120-640dpi" "Android 9.0+"
}
4() {
	Reseam_dl
	# Patch Twitch:
	get_patches_key "twitch-reseam"
	get_apk "tv.twitch.android.app" "twitch" "bundle_extract"
	split_editor "twitch" "twitch"
	patch "twitch" "reseam"
	# Patch Twitch Arm64-v8a:
	get_patches_key "twitch-reseam"
	split_editor "twitch" "twitch-arm64-v8a" "exclude" "split_config.armeabi_v7a split_config.x86 split_config.x86_64"
	patch "twitch-arm64-v8a" "reseam"
	# Patch Discord:
	patch_app "discord-reseam" "reseam" "com.discord" "discord" "bundle"
}
5() {
	Reseam_dl
	# Patch Pinterest:
	patch_app "pinterest-reseam" "reseam" "com.pinterest" "pinterest" "apk"
	# Patch Threads:
	# Arm64-v8a
	patch_app "threads-reseam" "reseam" "com.instagram.barcelona" "threads-arm64-v8a" "bundle" "arm64-v8a" "160-640dpi" "Android 9.0+"
}
6() {
	Reseam_dl
	# Patch Telegram:
	patch_app "telegram-reseam" "reseam" "org.telegram.messenger" "telegram" "apk"
}
7() {
	Reseam_dl
	# Patch Messenger:
	# Arm64-v8a
	patch_app "messenger-reseam" "reseam" "com.facebook.orca" "messenger-arm64-v8a" "apk" "arm64-v8a" "nodpi" "Android 9.0+"
}
8() {
	Reseam_dl
	# Patch Facebook:
	# Arm64-v8a
	patch_app "facebook-reseam" "reseam" "com.facebook.katana" "facebook-arm64-v8a" "bundle" "arm64-v8a" "nodpi" "Android 11+"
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
    7)
        7
        ;;
    8)
        8
        ;;
esac
