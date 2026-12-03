#!/bin/bash
# hxreborn builds for AliExpress and Network Analyzer
source ./src/build/utils.sh
#################################################
# Download requirements
dl_gh "morphe-desktop" "MorpheApp" "latest"
dl_gh "morphe-patches" "hxreborn" "latest"
#################################################
case "${1:-aliexpress}" in
	aliexpress)
		# Patch AliExpress (ARM64-v8a + ARMv7a)
		get_patches_key "aliexpress-hxreborn"
		detect_version "com.alibaba.aliexpresshd"
		get_apk "com.alibaba.aliexpresshd" "aliexpress" "apk" "" "nodpi" || exit 1
		patch "aliexpress" "hxreborn"
		;;
	network-analyzer)
		# Patch Network Analyzer (Universal bundle)
		get_patches_key "network-analyzer-hxreborn"
		detect_version "net.techet.netanalyzerlite.an"
		get_apk "net.techet.netanalyzerlite.an" "network-analyzer" "bundle" "universal" || exit 1
		patch "network-analyzer" "hxreborn"
		;;
	*)
		red_log "[-] Unknown hxreborn app: $1"
		exit 1
		;;
esac
