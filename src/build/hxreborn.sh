#!/bin/bash
# hxreborn builds for AliExpress, Network Analyzer, Showly, TradingView and Proton Mail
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
    protonmail)
        get_patches_key "protonmail-hxreborn"
        if ! versions=$(list_versions_morphe "ch.protonmail.android") || [[ -z "$versions" ]]; then
            red_log "[-] No compatible Proton Mail version in patch bundle"
            exit 1
        fi
        downloaded=false
        # Try only versions advertised by the selected patch bundle, newest first.
        while IFS= read -r candidate; do
            version=$candidate
            version_codes=""
            case "$version" in
                7.12.14) version_codes="19532" ;;
                7.12.13) version_codes="19432" ;;
                7.12.11) version_codes="19388" ;;
            esac
            rm -f ./download/protonmail.{apk,apkm} || exit 1
            if get_apk "ch.protonmail.android" "protonmail" "apk" "" "" "" "apkmirror" "$version_codes" &&
                verify_stock_apk ./download/protonmail.apk ch.protonmail.android "$candidate"; then
                downloaded=true
                break
            fi
        done < <(printf '%s\n' "$versions" | sort -rVu)
        [[ "$downloaded" == true ]] || { red_log "[-] No advertised compatible Proton Mail APK available"; exit 1; }
        MORPHE_STRICT=1 patch "protonmail" "hxreborn"
        ;;
    *)
        red_log "[-] Unknown build: $1"
        exit 1
        ;;
esac
