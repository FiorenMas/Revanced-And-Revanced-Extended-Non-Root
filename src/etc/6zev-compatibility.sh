#!/bin/bash
# Shared compatibility check for the exact published stable bundle and stock XAPK.
TVQA_REPO=6zev/morphe-patches
TVQA_CHOICE=6zev
TVQA_PACKAGE=dev.vodik7.tvquickactions.free
TVQA_VERSION=3.5.3-free

# Input: release JSON. Output: the sole .mpp asset name, if compatible.
tvqa_compatible_asset() (
    set -o pipefail
    local release=$1 tag asset metadata
    tag=$(jq -er '.tag_name' <<< "$release") || return 1
    asset=$(patch_assets stable <<< "$release" | jq -er 'map(select(.name | endswith(".mpp"))) | select(length == 1) | .[0].name') || return 1
    metadata=$(gh api --method GET "repos/$TVQA_REPO/contents/patches-list.json" -f "ref=$tag" --jq .content | base64 --decode) || return 1
    jq -e --arg package "$TVQA_PACKAGE" --arg version "$TVQA_VERSION" '
        any(.patches[]; .name == "Unlock premium" and
            any(.compatiblePackages[]?; .packageName == $package and
                any(.targets[]?; .isExperimental == false and
                    (.version == null or .version == $version) and
                    ((.versionCodes // []) | length == 0))))
    ' <<< "$metadata" >/dev/null || return 1
    printf '%s\n' "$asset"
)
