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
        pkg=net.techet.netanalyzerlite.an
        app=network-analyzer
        detect_version "$pkg"
        if [[ -z "$version" ]]; then
            red_log "[-] No compatible version found for $pkg"
            exit 1
        fi
        selected_version=$version
        # Retry the complete lookup, not just the last download URL. The same
        # stock version succeeded in Stable while Beta exhausted download retries.
        for attempt in 1 2 3; do
            version=$selected_version
            rm -f "./download/$app.apk" "./download/$app.apkm" || exit 1
            if get_apk "$pkg" "$app" "bundle" "universal" &&
                verify_stock_apk "./download/$app.apk" "$pkg" "$selected_version"; then
                patch "$app" "hxreborn"
                exit $?
            fi
            if [[ "$attempt" -lt 3 ]]; then
                yellow_log "[!] Network Analyzer $selected_version download attempt $attempt/3 failed; retrying full lookup"
                sleep $((attempt * 5))
            fi
        done
        red_log "[-] Could not download verified Network Analyzer $selected_version"
        exit 1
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
