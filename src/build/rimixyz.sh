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

# Android build-tools can emit extra whitespace or CRLF. Never accept multiple signers.
signer_digest() {
    local digest
    digest=$(sed -nE 's/^[[:space:]]*Signer #[0-9]+ certificate SHA-256 digest:[[:space:]]*([[:xdigit:]]{64})[[:space:]]*$/\1/p' <<< "$1")
    [[ "$digest" =~ ^[[:xdigit:]]{64}$ ]] || return 1
    printf '%s\n' "${digest,,}"
}

# Print the signing certificate digest of an APK, or of the base APK inside an
# APKM bundle (a merged APK is re-signed and no longer carries the original).
apk_signer() (
    local file=$1 expected_version=$2 dir target apksigner aapt signer entries entry badging cert
    [[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME/build-tools" ]] || return 1
    apksigner=$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n1)
    aapt=$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n1)
    [[ -x "$apksigner" && -x "$aapt" && -s "$file" ]] || return 1
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    target=$file
    # APKM base entries do not necessarily have the literal name base.apk.
    # Locate the original base by manifest package/version and absence of split=.
    if [[ "$file" == *.apkm ]]; then
        entries=$(unzip -Z1 "$file") || return 1
        target=""
        while IFS= read -r entry; do
            [[ "$entry" == *.apk ]] || continue
            unzip -p "$file" "$entry" > "$dir/candidate.apk" || return 1
            badging=$("$aapt" dump badging "$dir/candidate.apk") || continue
            badging=$(grep '^package:' <<< "$badging")
            [[ "$badging" == *"name='yqtrack.app' "* && "$badging" == *"versionName='$expected_version'"* && "$badging" != *" split="* ]] || continue
            [[ -z "$target" ]] || { yellow_log '[!] Multiple base APK candidates in APKMirror archive' >&2; return 1; }
            target=$dir/base.apk
            mv "$dir/candidate.apk" "$target" || return 1
        done <<< "$entries"
        [[ -n "$target" ]] || { yellow_log '[!] No matching base APK in APKMirror archive' >&2; return 1; }
    fi
    verify_stock_apk "$target" yqtrack.app "$expected_version" >&2 || return 1
    if ! cert=$("$apksigner" verify --print-certs "$target" 2>&1); then
        yellow_log '[!] APKMirror base APK signature verification failed' >&2
        printf '%s\n' "$cert" >&2
        return 1
    fi
    signer=$(signer_digest "$cert") || { yellow_log '[!] APKMirror base APK has no unique verified signer digest' >&2; return 1; }
    printf '%s\n' "$signer"
)

# Aptoide lists versions which may not have reached APKMirror yet. Accept only
# the requested package/version signed with the same certificate as the
# reference APKMirror release (second argument). A subshell keeps temporary
# files and traps isolated from the shared recipe.
get_17track_aptoide() (
    local selected_version=$1 reference_signer=$2 api=https://ws75.aptoide.com/api/7/app/get
    local metadata ids id urls url dir cert signer base_signer apksigner index=0
    local -a request=(curl --fail --silent --show-error --location --retry 2 --connect-timeout 15 --max-time 120 --proto '=https' --proto-redir '=https')
    [[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME/build-tools" ]] || { yellow_log "[!] Aptoide: Android build-tools not found"; return 1; }
    apksigner=$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n1)
    [[ -x "$apksigner" ]] || { yellow_log "[!] Aptoide: apksigner not found"; return 1; }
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
            cert=$("$apksigner" verify --print-certs "$dir/$index.apk") || break
            signer=$(signer_digest "$cert") || break
            [[ "$signer" == "$reference_signer" ]] || { yellow_log "[!] Aptoide: build $id is signed with ${signer:-no certificate}, expected $reference_signer"; break; }
            if [[ $index -eq 0 ]]; then
                base_signer=$signer
                verify_stock_apk "$dir/0.apk" yqtrack.app "$selected_version" || break
            fi
            [[ "$signer" == "$base_signer" ]] || break
            index=$((index + 1))
        done <<< "$urls"
        [[ $index -eq $(wc -l <<< "$urls") ]] || continue
        rm -f ./download/17track.apk || return 1
        if [[ $index -eq 1 ]]; then
            cp "$dir/0.apk" ./download/17track.apk || continue
        else
            # APKEditor supports merging a directory of APKs.
            java -jar "$APKEditor" m -i "$dir" -o ./download/17track.apk || continue
        fi
        # Keep the Universal release's existing architecture coverage.
        if verify_stock_apk ./download/17track.apk yqtrack.app "$selected_version" arm64-v8a armeabi-v7a x86_64; then
            return 0
        fi
    done <<< "$ids"
    rm -f ./download/17track.apk
    return 1
)

# Try the advertised versions, newest first. APKMirror returns the exact version
# or, when it is missing, the nearest older release (one upload scan per version).
# Such an older release is kept only as a fallback within the same major.minor
# series as the newest advertised version; its signing certificate is the
# reference an exact-version Aptoide build must match. Strict patching below
# aborts if the patches do not apply to the fallback build.
downloaded=false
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
            if verify_stock_apk ./download/17track.apk yqtrack.app "$candidate"; then
                downloaded=true
                break
            fi
        elif [[ -z "$fallback_version" && "$(cut -d. -f1,2 <<< "$version")" == "$series" ]] &&
            verify_stock_apk ./download/17track.apk yqtrack.app "$version"; then
            reference=./download/17track.apkm
            [[ -f "$reference" ]] || reference=./download/17track.apk
            fallback_signer=$(apk_signer "$reference" "$version") || yellow_log "[!] Cannot read the signing certificate of 17TRACK $version"
            fallback_version=$version
            mv ./download/17track.apk ./download/17track-fallback.apk || exit 1
        fi
    fi
    if [[ -z "$fallback_signer" ]]; then
        yellow_log "[!] Skipping Aptoide for 17TRACK $candidate: no APKMirror release to take the signing certificate from"
    else
        yellow_log "[!] Trying Aptoide for 17TRACK $candidate"
        rm -f ./download/17track.{apk,apkm} || exit 1
        version=$candidate
        if get_17track_aptoide "$candidate" "$fallback_signer"; then
            downloaded=true
            break
        fi
    fi
    yellow_log "[!] 17TRACK $candidate unavailable; trying next compatible version"
done < <(printf '%s\n' "$versions" | sort -rVu)

if [[ "$downloaded" == false && -n "$fallback_version" ]]; then
    yellow_log "[!] Using the nearest older APKMirror release, 17TRACK $fallback_version"
    rm -f ./download/17track.{apk,apkm} || exit 1
    mv ./download/17track-fallback.apk ./download/17track.apk || exit 1
    version=$fallback_version
    downloaded=true
fi
rm -f ./download/17track-fallback.apk || exit 1

if [[ "$downloaded" == false ]]; then
    red_log "[-] No compatible 17TRACK APK or older same-series APKMirror release available"
    exit 1
fi

# The shared Morphe command already uses --force. For this target, abort
# on any patch error instead of continuing with a partially patched APK.
MORPHE_STRICT=1 patch "17track" "rimixyz" || exit 1
[[ -s "./release/17track$patch_suffix-rimixyz.apk" ]] || {
    red_log "[-] 17TRACK patch produced no APK"
    exit 1
}
