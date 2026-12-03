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
    if (cd "$dir" && bash "src/build/$script" ${arg:+"$arg"}); then
        apks=("$dir"/release/*.apk)
        if ((${#apks[@]})); then
            mv "${apks[@]}" "$root/release/"
            has_apks=true
        else
            echo "No APK produced by $script $arg" >&2
            status=1
        fi
    else
        echo "Patch failed: $script $arg" >&2
        status=1
    fi
    echo '::endgroup::'
    rm -rf "$dir"
done <<< "$targets"
echo "has_apks=$has_apks" >> "$GITHUB_OUTPUT"
exit "$status"
