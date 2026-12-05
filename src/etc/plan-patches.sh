#!/bin/bash
# Gate the Free-edition target before creating real workflow jobs. Offline
# validation still plans the complete catalog through patch-matrix.sh directly.
set -euo pipefail
source src/etc/patch-release.sh
source src/etc/6zev-compatibility.sh
if [[ ${PATCH_ORG:-} == "$TVQA_CHOICE" ]] || {
    [[ -z ${PATCH_ORG:-} ]] && jq -e --arg choice "$TVQA_CHOICE" 'index($choice) != null' <<< "${PATCH_ORGS:-[]}" >/dev/null;
}; then
    if ! release=$(patch_release "$TVQA_REPO" stable) || ! tvqa_compatible_asset "$release"; then
        echo '::warning::6zev has no verified stable Free-edition package/version declaration; skipping tvQuickActions Free.'
        if [[ ${PATCH_ORG:-} == "$TVQA_CHOICE" ]]; then
            export PATCH_ORG='' PATCH_ORGS='[]'
        else
            PATCH_ORGS=$(jq -c --arg choice "$TVQA_CHOICE" 'map(select(. != $choice))' <<< "$PATCH_ORGS")
            export PATCH_ORGS
        fi
    fi
fi
sh src/etc/patch-matrix.sh
