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

# Aptoide lists versions which may not have reached APKMirror yet. Accept only
# the requested package/version and the existing 17TRACK signing certificate.
# A subshell keeps temporary files and traps isolated from the shared recipe.
get_17track_aptoide() (
    local selected_version=$1 api=https://ws75.aptoide.com/api/7/app/get
    local meta_api=https://ws2.aptoide.com/api/7/app/getMeta
    # APKMirror lists both fingerprints for the same developer certificate.
    # SHA-1 is only a discovery filter; APK acceptance still requires SHA-256.
    local sha1=16:1C:5B:8B:94:0B:90:A6:EA:64:A3:93:33:A4:B1:DF:85:1C:39:1A
    local sha256=8bd2be6f63c3a690560eeb969528cce3f66c018259aa175b355d1af5eb63ac51
    local query=${2:-} metadata records codes code id ids signed_id signed_ids="" version_filter base_urls base_url splits url dir cert signer apksigner index
    local -a request=(curl --fail --silent --show-error --location --retry 2 --connect-timeout 15 --max-time 120 --proto '=https' --proto-redir '=https')
    local -a split_urls
    [[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME/build-tools" ]] || {
        yellow_log "[!] Aptoide: Android build-tools directory not found"
        return 1
    }
    apksigner=$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n1)
    [[ -x "$apksigner" ]] || {
        yellow_log "[!] Aptoide: apksigner not available"
        return 1
    }

    # Package-only discovery can select a differently signed upload. Look up
    # the original signer independently, including exact version codes reported
    # by the versions list. Never infer a version code from the version name.
    # https://ws2.aptoide.com/api/7/app/getMeta?info=1
    records='[]'
    if metadata=$("${request[@]}" "$api/package_name=yqtrack.app/nodes=meta,versions/aab=1$query"); then
        records=$(jq -c --arg v "$selected_version" '
            select(.info.status == "OK") |
            [.nodes.meta.data, .nodes.versions.list[]?] |
            map(select(.file.vername == $v))
        ' <<< "$metadata") || records='[]'
    fi
    ids=$(jq -r '.[].id | numbers' <<< "${records:-[]}") || return 1
    codes=$(jq -r '[.[].file.vercode | numbers] | unique | .[]' <<< "${records:-[]}") || return 1
    for code in latest $codes; do
        version_filter=""
        [[ "$code" == latest ]] || version_filter="/vercode=$code"
        if metadata=$("${request[@]}" "$meta_api/package_name=yqtrack.app/signature=$sha1$version_filter"); then
            signed_id=$(jq -r --arg v "$selected_version" '
                select(.info.status == "OK") | .data |
                select(.package == "yqtrack.app" and .file.vername == $v) | .id | numbers
            ' <<< "$metadata") || continue
            if [[ -n "$signed_id" ]]; then
                green_log "[+] Aptoide: signer-filtered candidate $signed_id for $selected_version"
                signed_ids+=$'\n'"$signed_id"
            fi
        fi
    done
    ids=$(printf '%s\n' "$signed_ids" "$ids" | awk 'NF && !seen[$0]++')
    [[ -n "$ids" ]] || {
        yellow_log "[!] Aptoide: no matching app ID for $selected_version"
        return 1
    }

    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    while IFS= read -r id; do
        metadata=$("${request[@]}" "$api/app_id=$id/nodes=meta/aab=1$query") || continue
        metadata=$(jq -ce --arg v "$selected_version" '
            select(.info.status == "OK") | .nodes.meta.data |
            select(.package == "yqtrack.app" and .file.vername == $v and .obb == null) |
            select(all(.aab.splits[]?; .path | type == "string" and startswith("https://")))
        ' <<< "$metadata") || {
            yellow_log "[!] Aptoide: invalid metadata or split URLs for app ID $id"
            continue
        }
        base_urls=$(jq -er '[.file.path, .file.path_alt] |
            map(select(type == "string" and startswith("https://"))) |
            reduce .[] as $url ([]; if index($url) == null then . + [$url] else . end) | .[]' <<< "$metadata") || continue
        splits=$(jq -r '.aab.splits[]?.path' <<< "$metadata") || continue
        split_urls=()
        if [[ -n "$splits" ]]; then
            mapfile -t split_urls <<< "$splits"
        fi

        # Retry the other advertised base URL even if the first downloaded
        # successfully but failed certificate or package/version verification.
        while IFS= read -r base_url; do
            rm -f "$dir"/*.apk ./download/17track.apk || return 1
            index=0
            for url in "$base_url" "${split_urls[@]}"; do
                "${request[@]}" -o "$dir/$index.apk" "$url" || break
                cert=$("$apksigner" verify --print-certs "$dir/$index.apk") || {
                    yellow_log "[!] Aptoide: APK $index failed signature verification (app ID $id)"
                    break
                }
                signer=$(sed -n 's/^Signer #[0-9][0-9]* certificate SHA-256 digest: //p' <<< "$cert")
                [[ "$signer" == "$sha256" ]] || {
                    yellow_log "[!] Aptoide: unexpected signing certificate for APK $index (app ID $id)"
                    yellow_log "[!] Aptoide: expected $sha256; observed ${signer:-missing}"
                    break
                }
                if [[ $index -eq 0 ]] && ! verify_stock_apk "$dir/0.apk" yqtrack.app "$selected_version"; then
                    yellow_log "[!] Aptoide: base APK package or version mismatch (app ID $id)"
                    break
                fi
                index=$((index + 1))
            done
            [[ $index -eq $((${#split_urls[@]} + 1)) ]] || continue
            if [[ $index -eq 1 ]]; then
                cp "$dir/0.apk" ./download/17track.apk || continue
            else
                java -jar "$APKEditor" m -i "$dir" -o ./download/17track.apk || {
                    yellow_log "[!] Aptoide: split merge failed (app ID $id)"
                    continue
                }
            fi
            # Keep the Universal release's existing architecture coverage.
            if verify_stock_apk ./download/17track.apk yqtrack.app "$selected_version" arm64-v8a armeabi-v7a x86_64; then
                return 0
            fi
            yellow_log "[!] Aptoide: merged APK failed package, version or Universal ABI verification (app ID $id)"
        done <<< "$base_urls"
    done <<< "$ids"
    rm -f ./download/17track.apk
    return 1
)

# Aptoide can filter the split list by device capabilities. Request a
# broad architecture/density set instead of relying on the API defaults.
# See https://partners-center-be.aptoide.com/partners_api_doc/en (sections 1.4, 2.4.2).
aptoide_query=$(printf %s 'maxSdk=33&maxScreen=xlarge&maxGles=3.2&myCPU=arm64-v8a,armeabi-v7a,x86,x86_64&myDensity=120,160,213,240,320,480,640' | base64 -w0 | tr '/+' '_-' | tr -d '=')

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
    if get_17track_aptoide "$candidate" "/q=$aptoide_query"; then
        downloaded=true
        break
    fi
    yellow_log "[!] Retrying Aptoide without device filtering for 17TRACK $candidate"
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
