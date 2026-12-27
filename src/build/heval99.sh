#!/bin/bash
# heval99 builds for Truecaller, Shazam, FX File Explorer and CamScanner
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "heval99/Heval-Morphe-Patches"
#################################################
case "${1:-truecaller}" in
    truecaller)
        # Patch Truecaller Arm64-v8a
        get_patches_key "truecaller-heval99"
        # APKMirror also offers Android 12L+ variants of the same version.
        # Keep the Android 11-compatible variants; never fall back to 12L+.
        get_apk "com.truecaller" "truecaller-arm64-v8a" "bundle" "arm64-v8a" "" 'Android \(8\.0\|9\.0\|10\|11\)+' || exit 1
        patch "truecaller-arm64-v8a" "heval99"
        ;;
    shazam)
        # Patch Shazam (Arm64-v8a)
        get_patches_key "shazam-heval99"
        detect_version "com.shazam.android"
        get_apk "com.shazam.android" "shazam-arm64-v8a" "bundle" "arm64-v8a"
        patch "shazam-arm64-v8a" "heval99"
        ;;
    fx-file-explorer)
        # Patch FX File Explorer (Universal)
        get_patches_key "fx-file-explorer-heval99"
        detect_version "nextapp.fx"
        get_apk "nextapp.fx" "fx-file-explorer" "apk"
        patch "fx-file-explorer" "heval99"
        ;;
    camscanner)
        # CamScanner is currently available in the Heval pre-release channel.
        get_patches_key "camscanner-heval99"
        # Use APKPure directly for the build suffix missing from APKMirror.
        get_apk "com.intsig.camscanner" "camscanner" "bundle" "arm64-v8a" "" "" "apkpure" || exit 1
        patch "camscanner" "heval99"
        ;;
    *)
        red_log "[-] Unknown build: $1"
        exit 1
        ;;
esac
