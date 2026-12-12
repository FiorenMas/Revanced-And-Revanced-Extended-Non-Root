#!/bin/bash
# MightyMich build for WhatsApp; try advertised versions without relaxing patch failures.
source ./src/build/utils.sh
morphe_requirements "mich111discord/MightyMichs-Patches"
pkg=com.whatsapp
app=whatsapp-arm64-v8a
if ! versions=$(list_versions_morphe "$pkg") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible version found for $pkg"
    exit 1
fi
# Try the versions advertised by the selected release, newest first. Strict
# patching, rather than a release-specific exception, determines the fallback.
ordered_versions=$(printf '%s\n' "$versions" | sort -rVu)
while IFS= read -r candidate; do
    [[ -n "$candidate" ]] || continue
    version=$candidate
    rm -f "./download/$app.apk" "./download/$app.apkm" "./release/$app$patch_suffix-mightymich.apk" || exit 1
    green_log "[+] Trying advertised WhatsApp version $candidate"
    if get_apk "$pkg" "$app" "bundle" &&
        verify_stock_apk "./download/$app.apk" "$pkg" "$candidate" arm64-v8a; then
        # patch exits on failure; isolate attempts and preserve full patch selection.
        if (export MORPHE_STRICT=1; get_patches_key "whatsapp-mightymich" && patch "$app" "mightymich") &&
            [[ -s "./release/$app$patch_suffix-mightymich.apk" ]]; then
            green_log "[+] WhatsApp patched successfully: $candidate"
            exit 0
        fi
        yellow_log "[!] WhatsApp $candidate failed strict patching or produced no APK; trying next advertised version"
    else
        yellow_log "[!] WhatsApp $candidate unavailable or invalid; trying next advertised version"
    fi
    rm -f "./release/$app$patch_suffix-mightymich.apk" || exit 1
done <<< "$ordered_versions"
red_log "[-] No advertised WhatsApp version downloaded and patched successfully"
exit 1
