#!/bin/bash
# hxreborn builds for AliExpress, Network Analyzer, Showly and TradingView
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "hxreborn/morphe-patches"
#################################################
case "${1:-aliexpress}" in
    aliexpress)
        # Patch AliExpress (ARM64-v8a + ARMv7a)
        get_patches_key "aliexpress-hxreborn"
        detect_version "com.alibaba.aliexpresshd"
        get_apk "com.alibaba.aliexpresshd" "aliexpress" "apk" "" "nodpi"
        patch "aliexpress" "hxreborn"
        ;;
    network-analyzer)
        # Patch Network Analyzer (Universal)
        get_patches_key "network-analyzer-hxreborn"
        detect_version "net.techet.netanalyzerlite.an"
        get_apk "net.techet.netanalyzerlite.an" "network-analyzer" "bundle" "universal"
        patch "network-analyzer" "hxreborn"
        ;;
    showly)
        # Patch Showly (Universal)
        get_patches_key "showly-hxreborn"
        detect_version "com.michaldrabik.showly2"
        if [[ -z "$version" ]]; then
            red_log "[-] No compatible version found for com.michaldrabik.showly2"
            exit 1
        fi
        get_apk "com.michaldrabik.showly2" "showly" "apk" || exit 1
        patch "showly" "hxreborn"
        ;;
    tradingview)
        # Merge stock splits when needed.
        get_patches_key "tradingview-hxreborn"
        get_apk "com.tradingview.tradingviewapp" "tradingview" "bundle" "universal" || exit 1
        patch "tradingview" "hxreborn"
        ;;
    *)
        red_log "[-] Unknown build: $1"
        exit 1
        ;;
esac
