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

# Validate every target before starting any builds.
targets=$(jq -ce 'if type == "array" and length > 0 and all(.[];
    (.script | type == "string" and test("^[A-Za-z0-9_-]+\\.sh$")) and (.arg | type == "string"))
    then .[] else error("Invalid or empty target list") end' <<< "$PATCH_TARGETS")
while IFS= read -r target; do
    script=$(jq -r '.script' <<< "$target")
    [[ -f "src/build/$script" ]] || { echo "::error::Missing patch script: $script"; exit 1; }
done <<< "$targets"

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    printf '### Patch targets\n\n| Recipe | Argument | Result | APKs | Seconds |\n| --- | --- | --- | ---: | ---: |\n' >> "$GITHUB_STEP_SUMMARY"
fi
while IFS= read -r target; do
    script=$(jq -r '.script' <<< "$target")
    arg=$(jq -r '.arg' <<< "$target")
    dir=$(mktemp -d "$work/target.XXXXXX")
    cp -a src "$dir/"
    started=$SECONDS
    result=failed
    count=0
    echo "::group::Patch $script ${arg:-<default>}"
    if (cd "$dir" && bash "src/build/$script" ${arg:+"$arg"}); then
        apks=("$dir"/release/*.apk)
        if ((${#apks[@]})); then
            valid=true
            for apk in "${apks[@]}"; do
                if [[ ! -s "$apk" || -e "$root/release/${apk##*/}" ]] || ! unzip -tq "$apk"; then
                    echo "::error::Invalid or duplicate APK: ${apk##*/}"
                    valid=false
                fi
            done
            if [[ "$valid" == true ]]; then
                mv "${apks[@]}" "$root/release/"
                count=${#apks[@]}
                has_apks=true
                result=success
                printf 'Produced: %s\n' "${apks[@]##*/}"
            fi
        else
            echo "::error::No APK produced by $script $arg"
        fi
    else
        rc=$?
        echo "::error::Patch failed: $script $arg (exit $rc); discarding this target's APKs"
    fi
    elapsed=$((SECONDS - started))
    echo "Result: $result; APKs: $count; duration: ${elapsed}s"
    echo '::endgroup::'
    if [[ "$result" == success ]]; then
        succeeded=$((succeeded + 1))
    else
        failed=$((failed + 1))
        status=1
    fi
    if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
        printf '| %s | %s | %s | %s | %s |\n' "$script" "${arg:-default}" "$result" "$count" "$elapsed" >> "$GITHUB_STEP_SUMMARY"
    fi
    rm -rf "$dir"
done <<< "$targets"
printf 'Targets: %s succeeded, %s failed\n' "$succeeded" "$failed"
printf 'has_apks=%s\n' "$has_apks" >> "$GITHUB_OUTPUT"
exit "$status"
