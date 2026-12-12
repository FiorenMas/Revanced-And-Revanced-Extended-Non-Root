#!/bin/bash
# rimixyz build for 17TRACK
source ./src/build/utils.sh
#################################################
# Download requirements
morphe_requirements "rimixyz/morphe-patches"
#################################################
get_patches_key "17track-rimixyz"
# Preserve the published Universal variant's existing ABI contract.
required_abis=(arm64-v8a armeabi-v7a x86_64)
if ! versions=$(list_versions_morphe "yqtrack.app") || [[ -z "$versions" ]]; then
    red_log "[-] No compatible version found for yqtrack.app"
    exit 1
fi

# Print the verified signing identity of an APK, or of the base APK inside an
# APKM bundle (a merged APK is re-signed and no longer carries the original).
apk_signer() (
    local file=$1 dir target apksigner cert entries line signer single="" v30="" v31=""
    local single_pattern='^Signer #1 certificate SHA-256 digest:[[:space:]]*([[:xdigit:]]{64})[[:space:]]*$'
    local rotation_pattern='^V3\.([01]) Signer: \(minSdkVersion=([0-9]+), maxSdkVersion=([0-9]+)\) certificate SHA-256 digest:[[:space:]]*([[:xdigit:]]{64})[[:space:]]*$'
    local sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
    [[ -n "$sdk" && -d "$sdk/build-tools" ]] || { echo "Android build-tools not found" >&2; return 1; }
    apksigner=$(find "$sdk/build-tools" -type f -executable -name apksigner | sort -V | tail -n1)
    [[ -x "$apksigner" && -s "$file" ]] || { echo "apksigner or input APK missing: $file" >&2; return 1; }
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    target=$file
    if [[ "$file" == *.apkm ]]; then
        # Never use the container or the re-signed merged APK as the reference.
        entries=$(unzip -Z1 "$file") || return 1
        if ! grep -Fxq base.apk <<< "$entries"; then
            yellow_log "[!] APKMirror bundle does not contain base.apk" >&2
            return 1
        fi
        target=$dir/base.apk
        unzip -p "$file" base.apk > "$target" || return 1
    fi
    # Do not accept certificate output from an unsuccessful verification.
    if ! cert=$("$apksigner" verify --print-certs "$target"); then
        printf 'APK signature verification failed for %s\n%s\n' "$file" "$cert" >&2
        return 1
    fi
    # Newer apksigner versions report rotated keys separately for SDK ranges.
    # Match the complete verified identity, never just one key or a source stamp.
    while IFS= read -r line; do
        case "$line" in
            'Source Stamp Signer:'*) continue ;;
            *' certificate SHA-256 digest:'*) ;;
            *) continue ;;
        esac
        if [[ "$line" =~ $single_pattern && -z "$single" ]]; then
            single=${BASH_REMATCH[1],,}
        elif [[ "$line" =~ $rotation_pattern ]]; then
            signer="${BASH_REMATCH[2]}:${BASH_REMATCH[3]}:${BASH_REMATCH[4],,}"
            case "${BASH_REMATCH[1]}" in
                0) [[ -z "$v30" ]] || return 1; v30=$signer ;;
                1) [[ -z "$v31" ]] || return 1; v31=$signer ;;
            esac
        else
            printf 'Unexpected or multiple APK signer digests for %s\n' "$file" >&2
            return 1
        fi
    done <<< "$cert"
    if [[ -n "$single" && -z "$v30" && -z "$v31" ]]; then
        printf 'single:%s\n' "$single"
    elif [[ -z "$single" && -n "$v30" && -n "$v31" ]]; then
        printf 'v3.0:%s;v3.1:%s\n' "$v30" "$v31"
    else
        printf 'No complete, unambiguous APK signing identity for %s\n' "$file" >&2
        return 1
    fi
)

# Aptoide lists versions which may not have reached APKMirror yet. Accept only
# the requested package/version signed with the same verified signing identity as the
# reference APKMirror release (second argument). A subshell keeps temporary
# files and traps isolated from the shared recipe.
get_17track_aptoide() (
    local selected_version=$1 reference_signer=$2 api=https://ws75.aptoide.com/api/7/app/get
    local metadata ids id urls url dir signer base_signer index=0 apk entries available_abis arch missing_abi
    local -a request=(curl --fail --silent --show-error --location --retry 2 --connect-timeout 15 --max-time 120 --proto '=https' --proto-redir '=https')
    metadata=$("${request[@]}" "$api/package_name=yqtrack.app/nodes=meta,versions/aab=1") || { yellow_log "[!] Aptoide: version list request failed"; return 1; }
    ids=$(jq -er --arg v "$selected_version" '
        select(.info.status == "OK") |
        [.nodes.meta.data, .nodes.versions.list[]?] |
        map(select(.file.vername == $v) | .id | select(type == "number")) | unique | .[]
    ' <<< "$metadata") || { yellow_log "[!] Aptoide: no entry for version $selected_version in the response"; return 1; }

    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    while IFS= read -r id; do
        metadata=$("${request[@]}" "$api/app_id=$id/nodes=meta/aab=1") || continue
        urls=$(jq -er --arg v "$selected_version" '
            select(.info.status == "OK") | .nodes.meta.data |
            select(.package == "yqtrack.app" and .file.vername == $v and .obb == null) |
            [.file.path, (.aab.splits[]?.path)] |
            select(all(.[]; type == "string" and startswith("https://"))) | .[]
        ' <<< "$metadata") || continue
        [[ -n "$urls" ]] || { yellow_log "[!] Aptoide: no usable download URLs for build $id"; continue; }
        rm -f "$dir"/*.apk || return 1
        index=0
        base_signer=""
        while IFS= read -r url; do
            # The first URL is the base APK; subsequent URLs are its splits.
            "${request[@]}" -o "$dir/$index.apk" "$url" || { yellow_log "[!] Aptoide: download failed for build $id"; break; }
            signer=$(apk_signer "$dir/$index.apk") || break
            [[ "$signer" == "$reference_signer" ]] || { yellow_log "[!] Aptoide: build $id has a different verified signing identity"; break; }
            if [[ $index -eq 0 ]]; then
                base_signer=$signer
                verify_stock_apk "$dir/0.apk" yqtrack.app "$selected_version" || break
            fi
            [[ "$signer" == "$base_signer" ]] || break
            index=$((index + 1))
        done <<< "$urls"
        [[ $index -eq $(wc -l <<< "$urls") ]] || continue
        # Reject an incomplete split set before spending time merging it.
        available_abis=""
        for apk in "$dir"/*.apk; do
            entries=$(unzip -Z1 "$apk") || continue 2
            available_abis+=$'\n'$(awk -F/ '$1 == "lib" && NF == 3 && $3 ~ /[.]so$/ { print $2 }' <<< "$entries")
        done
        missing_abi=""
        for arch in "${required_abis[@]}"; do
            if ! grep -Fxq "$arch" <<< "$available_abis"; then
                missing_abi=$arch
                break
            fi
        done
        if [[ -n "$missing_abi" ]]; then
            yellow_log "[!] Aptoide: build $id is missing required ABI $missing_abi before merge"
            continue
        fi
        rm -f ./download/17track.apk || return 1
        if [[ $index -eq 1 ]]; then
            cp "$dir/0.apk" ./download/17track.apk || continue
        else
            # APKEditor supports merging a directory of APKs.
            java -jar "$APKEditor" m -i "$dir" -o ./download/17track.apk || continue
        fi
        # Keep the Universal release's existing architecture coverage.
        if verify_stock_apk ./download/17track.apk yqtrack.app "$selected_version" "${required_abis[@]}"; then
            return 0
        fi
        yellow_log "[!] Aptoide: merged build $id does not meet the Universal APK requirements"
    done <<< "$ids"
    rm -f ./download/17track.apk
    return 1
)

# Try the advertised versions, newest first. APKMirror returns the exact version
# or, when it is missing, the nearest older release (one upload scan per version).
# Such an older release is kept only as a fallback within the same major.minor
# series as the newest advertised version; its verified signing identity is the
# reference an exact-version Aptoide build must match. Try strict patching
# for each verified download before proceeding to the next candidate.
patch_17track() (
    local output="./release/17track$patch_suffix-rimixyz.apk"
    rm -f "$output" || return 1
    if (MORPHE_STRICT=1 patch "17track" "rimixyz") && [[ -s "$output" ]]; then
        return 0
    fi
    rm -f "$output" || return 1
    yellow_log "[!] 17TRACK $version failed strict patching or produced no APK"
    return 1
)

fallback_version=""
fallback_signer=""
series=$(printf '%s\n' "$versions" | sort -rV | head -n1 | cut -d. -f1,2)
rm -f ./download/17track-fallback.apk || exit 1
while IFS= read -r candidate; do
    rm -f ./download/17track.{apk,apkm} || exit 1
    version=$candidate
    near_version=1
    if get_apk "yqtrack.app" "17track" "bundle"; then
        if [[ "$version" == "$candidate" ]]; then
            if verify_stock_apk ./download/17track.apk yqtrack.app "$candidate" "${required_abis[@]}" && patch_17track; then
                exit 0
            fi
        elif [[ -z "$fallback_version" && "$(cut -d. -f1,2 <<< "$version")" == "$series" ]] &&
            verify_stock_apk ./download/17track.apk yqtrack.app "$version" "${required_abis[@]}"; then
            reference=./download/17track.apkm
            [[ -f "$reference" ]] || reference=./download/17track.apk
            fallback_signer=$(apk_signer "$reference") || yellow_log "[!] Cannot establish the signing identity of 17TRACK $version"
            fallback_version=$version
            mv ./download/17track.apk ./download/17track-fallback.apk || exit 1
        fi
    fi
    if [[ -z "$fallback_signer" ]]; then
        yellow_log "[!] Skipping Aptoide for 17TRACK $candidate: no verified APKMirror signing identity"
    else
        yellow_log "[!] Trying Aptoide for 17TRACK $candidate"
        rm -f ./download/17track.{apk,apkm} || exit 1
        version=$candidate
        if get_17track_aptoide "$candidate" "$fallback_signer" && patch_17track; then
            rm -f ./download/17track-fallback.apk || exit 1
            exit 0
        fi
    fi
    yellow_log "[!] 17TRACK $candidate unavailable, invalid or failed strict patching; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

if [[ -n "$fallback_version" ]]; then
    yellow_log "[!] Using the nearest older APKMirror release, 17TRACK $fallback_version"
    rm -f ./download/17track.{apk,apkm} || exit 1
    mv ./download/17track-fallback.apk ./download/17track.apk || exit 1
    version=$fallback_version
    if patch_17track; then
        exit 0
    fi
fi
red_log "[-] No compatible 17TRACK APK or older same-series APKMirror release patched successfully"
exit 1
