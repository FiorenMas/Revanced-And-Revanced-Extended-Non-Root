#!/bin/bash
# Run each target in a fresh directory so patch bundles, tools and APKs cannot mix.
set -euo pipefail
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$root/release"
shopt -s nullglob
status=0
has_apks=false
succeeded=0
failed=0
ready=0
summary=()

# Validate the target list before starting any builds.
targets=$(jq -ce 'if type == "array" and length > 0 then .[] else error("Empty target list") end' <<< "$PATCH_TARGETS")
while IFS= read -r target; do
    script=$(jq -er '.script' <<< "$target")
    arg=$(jq -r '.arg' <<< "$target")
    if [[ ! "$script" =~ ^[A-Za-z0-9_-]+\.sh$ || ! -f "src/build/$script" ]]; then
        echo "Invalid patch script: $script" >&2
        exit 1
    fi
    dir=$(mktemp -d "$work/target.XXXXXX")
    cp -a src "$dir/"
    echo "::group::Patch $script $arg"
    result=failed
    count=0
    if (cd "$dir" && bash "src/build/$script" ${arg:+"$arg"}); then
        apks=("$dir"/release/*.apk)
        valid=true
        for apk in "${apks[@]}"; do
            if [[ ! -s "$apk" || -e "$root/release/${apk##*/}" ]]; then
                echo "::error::Empty or duplicate APK: ${apk##*/}"
                valid=false
            fi
        done
        if ((${#apks[@]})) && [[ "$valid" == true ]]; then
            mv "${apks[@]}" "$root/release/"
            count=${#apks[@]}
            ready=$((ready + count))
            has_apks=true
            result=success
            succeeded=$((succeeded + 1))
            printf 'APK ready for release: %s\n' "${apks[@]##*/}"
        else
            echo "::error::No valid APK set produced by $script $arg"
        fi
    else
        rc=$?
        echo "::error::Patch failed: $script $arg (exit $rc)"
    fi
    if [[ "$result" == failed ]]; then
        status=1
        failed=$((failed + 1))
    fi
    summary+=("| $script $arg | $result | $count |")
    echo '::endgroup::'
    rm -rf "$dir"
done <<< "$targets"
printf 'Targets: %s succeeded, %s failed; APKs ready: %s\n' "$succeeded" "$failed" "$ready"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    {
        printf '### Patch target results\n\n| Target | Result | APKs ready |\n| --- | --- | ---: |\n'
        printf '%s\n' "${summary[@]}"
        printf '\n%s succeeded, %s failed; %s APKs ready for release.\n' "$succeeded" "$failed" "$ready"
    } >> "$GITHUB_STEP_SUMMARY"
fi
echo "has_apks=$has_apks" >> "$GITHUB_OUTPUT"
exit "$status"
