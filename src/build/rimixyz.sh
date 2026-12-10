#!/bin/bash
# rimixyz build for 17TRACK
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "rimixyz/morphe-patches"
#################################################
get_patches_key "17track-rimixyz"
if ! versions=$(list_versions_morphe "yqtrack.app") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible version found for yqtrack.app"
    exit 1
fi

# apksigner output varies across Build Tools releases and signing schemes.
# Only read APK signer certificates, not source-stamp or public-key digests.
get_17track_signer() {
    sed -nE 's/^(Signer (#[0-9]+|\(.*\))|V[0-9]+(\.[0-9]+)* Signer[^:]*:)[[:blank:]]+certificate SHA-256 digest:[[:blank:]]*//p' |
        sed 's/[[:space:]]*$//' | tr '[:upper:]' '[:lower:]' | sort -u
}

# Aptoide lists versions which may not have reached APKMirror yet. Accept only
# the requested package/version and a signer verified independently via APKMirror.
# A subshell keeps temporary files and traps isolated from the shared recipe.
get_17track_aptoide() (
    local selected_version=$1 api=https://ws75.aptoide.com/api/7/app/get
    local metadata ids id files paths url dir cert signer apksigner aapt min_sdk index
    local reference_name reference_apk reference_badging trusted_signer
    local -a request=(curl --fail --silent --show-error --location --retry 2 --connect-timeout 15 --max-time 120 --proto '=https' --proto-redir '=https')
    local -a architectures=(arm64-v8a armeabi-v7a x86_64)
    [[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME/build-tools" ]] || {
        yellow_log "[!] Android build tools unavailable for Aptoide verification"
        return 1
    }
    apksigner=$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n1)
    aapt=$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n1)
    [[ -x "$apksigner" && -x "$aapt" ]] || return 1
    metadata=$("${request[@]}" "$api/package_name=yqtrack.app/nodes=meta,versions/aab=1") || return 1
    ids=$(jq -er --arg v "$selected_version" '
        select(.info.status == "OK") |
        [.nodes.meta.data, .nodes.versions.list[]?] |
        map(select((.file.vername // .vername) == $v) | .id | select(type == "number")) | unique | .[]
    ' <<< "$metadata") || {
        yellow_log "[!] Aptoide has no app ID for 17TRACK $selected_version"
        return 1
    }

    dir=$(mktemp -d) || return 1
    reference_name="17track-reference-${dir##*.}"
    trap 'rm -rf "$dir" "./download/$reference_name" "./download/$reference_name.apkm" "./download/$reference_name.apk"' EXIT
    # Use the latest APKMirror stock APK only as an independent signing reference.
    # Do not merge its splits or substitute its version for the patch target.
    yellow_log "[!] Resolving the 17TRACK signing certificate from APKMirror"
    if ! version= _get_apkmirror "yqtrack.app" "$reference_name" "bundle_extract"; then
        yellow_log "[!] Could not retrieve an independent 17TRACK signing reference"
        return 1
    fi
    reference_apk="./download/$reference_name/base.apk"
    [[ -s "$reference_apk" ]] || reference_apk="./download/$reference_name.apk"
    reference_badging=$("$aapt" dump badging "$reference_apk") || return 1
    grep '^package:' <<< "$reference_badging" | grep -Fq "package: name='yqtrack.app' " || return 1
    yellow_log "[!] Verifying 17TRACK reference with $apksigner"
    cert=$("$apksigner" verify --print-certs "$reference_apk") || return 1
    trusted_signer=$(get_17track_signer <<< "$cert")
    if [[ ! "$trusted_signer" =~ ^[[:xdigit:]]{64}$ ]]; then
        yellow_log "[!] Could not establish a single verified 17TRACK reference signer"
        printf '%s\n' "$cert"
        return 1
    fi
    while IFS= read -r id; do
        yellow_log "[!] Checking Aptoide app ID $id for 17TRACK $selected_version"
        metadata=$("${request[@]}" "$api/app_id=$id/nodes=meta/aab=1") || continue
        # Aptoide documents both primary and alternate base download paths.
        # Keep one row per APK, so a failed primary URL can use its alternate.
        # Upgrade HTTP metadata URLs to HTTPS; curl still forbids HTTP redirects.
        files=$(jq -ec --arg v "$selected_version" '
            select(.info.status == "OK") |
            .nodes.meta.data as $app | ($app.aab // .nodes.aab) as $bundle |
            select($app.package == "yqtrack.app" and $app.file.vername == $v and $app.obb == null) |
            select($bundle == null or ($bundle.splits | type == "array" and length > 0)) |
            [$app.file, $bundle.splits[]?] |
            map([.path, .path_alt] |
                map(strings | select(test("^https?://")) | sub("^http://"; "https://")) |
                if length == 2 and .[0] == .[1] then .[:1] else . end) |
            select(all(.[]; length > 0)) | .[]
        ' <<< "$metadata") || {
            yellow_log "[!] Aptoide ID $id has no complete HTTPS APK metadata"
            continue
        }
        rm -f "$dir"/*.apk ./download/17track.apk || return 1
        index=0
        min_sdk=""
        while IFS= read -r paths; do
            local -a candidates=()
            mapfile -t candidates < <(jq -r '.[]' <<< "$paths")
            local valid=false
            for url in "${candidates[@]}"; do
                rm -f "$dir/$index.apk" || return 1
                "${request[@]}" -o "$dir/$index.apk" "$url" || continue
                if [[ $index -eq 0 ]]; then
                    # Splits may omit minSdkVersion; verify them using the base APK's SDK floor.
                    min_sdk=$("$aapt" dump badging "$dir/0.apk" | sed -n "s/^sdkVersion:'\\([0-9]*\\)'$/\\1/p")
                    [[ "$min_sdk" =~ ^[0-9]+$ ]] || continue
                    verify_stock_apk "$dir/0.apk" yqtrack.app "$selected_version" || continue
                fi
                cert=$("$apksigner" verify --min-sdk-version "$min_sdk" --print-certs "$dir/$index.apk") || continue
                signer=$(get_17track_signer <<< "$cert")
                if [[ ! "$signer" =~ ^[[:xdigit:]]{64}$ ]]; then
                    yellow_log "[!] Could not establish a single verified signer for Aptoide ID $id APK $index"
                    printf '%s\n' "$cert"
                    continue
                fi
                if [[ "$signer" != "$trusted_signer" ]]; then
                    yellow_log "[!] Aptoide ID $id APK $index has an untrusted signer: $signer"
                    continue
                fi
                valid=true
                break
            done
            if [[ "$valid" != true ]]; then
                yellow_log "[!] Could not download and verify Aptoide ID $id APK $index"
                break
            fi
            index=$((index + 1))
        done <<< "$files"
        [[ $index -eq $(wc -l <<< "$files") ]] || continue
        if [[ $index -eq 1 ]]; then
            cp "$dir/0.apk" ./download/17track.apk || continue
        else
            java -jar "$APKEditor" m -i "$dir" -o ./download/17track.apk || {
                yellow_log "[!] Could not merge Aptoide ID $id splits"
                continue
            }
        fi
        # Keep the Universal release's existing architecture coverage.
        if verify_stock_apk ./download/17track.apk yqtrack.app "$selected_version" "${architectures[@]}"; then
            return 0
        fi
        yellow_log "[!] Aptoide ID $id does not provide the required package, version and architectures"
    done <<< "$ids"
    rm -f ./download/17track.apk
    return 1
)

# Try all advertised versions first, newest first.
# 3.1.6896.1 is not listed on APKMirror; 3.1.6896 is a separate,
# unconfirmed compatibility candidate, not an alias for the same APK.
downloaded=false
while IFS= read -r candidate; do
    version=$candidate
    rm -f ./download/17track.{apk,apkm} || exit 1
    if get_apk "yqtrack.app" "17track" "bundle" &&
        verify_stock_apk ./download/17track.apk yqtrack.app "$candidate"; then
        downloaded=true
        break
    fi
    yellow_log "[!] Trying Aptoide for 17TRACK $version"
    rm -f ./download/17track.{apk,apkm} || exit 1
    version=$candidate
    if get_17track_aptoide "$candidate"; then
        downloaded=true
        break
    fi
    yellow_log "[!] 17TRACK $version unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

# Keep this fallback specific to the known version mismatch. Do not use an
# arbitrary older APK or apply it to future unrelated patch versions.
if [[ "$downloaded" == false ]] && grep -Fxq '3.1.6896.1' <<< "$versions" && ! grep -Fxq '3.1.6896' <<< "$versions"; then
    yellow_log "[!] Trying APKMirror 3.1.6896 (compatibility not confirmed)"
    version=3.1.6896
    rm -f ./download/17track.{apk,apkm} || exit 1
    if get_apk "yqtrack.app" "17track" "bundle" && [[ -s ./download/17track.apk ]] &&
        printf '%s  %s\n' 'a1e8f14cf94e11b2ff4a46e26acdb92fd767473f4518d52d84072c1d71f3fb08' './download/17track.apkm' | sha256sum --check; then
        downloaded=true
    fi
fi

if [[ "$downloaded" == false ]]; then
    red_log "[-] No compatible 17TRACK APK or verified fallback available from APKMirror or Aptoide"
    exit 1
fi

# The shared Morphe command already uses --force. For this target, abort
# on any patch error instead of continuing with a partially patched APK.
MORPHE_STRICT=1 patch "17track" "rimixyz" || exit 1
[[ -s "./release/17track$patch_suffix-rimixyz.apk" ]] || {
    red_log "[-] 17TRACK patch produced no APK"
    exit 1
}
