#!/bin/sh
# Expand selected providers into isolated build targets and bounded runner batches.
set -eu

output=$(jq -er '
    def emit($name; $value): "\($name)=\($value | tojson)";
    def batches($channel):
        map(select(.batch == $channel))
        | [range(0; length; 3) as $i | .[$i:$i+3]
           | {name: (map(.app + " - " + .label) | join("; ")), setup: "", targets: map(.target)}];
    def jobs:
        [.[] | . as $provider | .targets | to_entries[]
            | {label: $provider.label, batch: ($provider.batch // ""),
               setup: ($provider.setup // ""), app: .value,
               target: {script: $provider.script, arg: .key}}]
        | ([.[] | select(.batch == "")
            | {name: (.app + " - " + .label), setup, targets: [.target]}]
           + batches("stable") + batches("beta"));

    . as $providers
    | ($providers | map(.choice)) as $known
    | (env.PATCH_ORGS // "[]" | if . == "" then "[]" else . end | fromjson) as $scheduled
    | (if (env.PATCH_ORG // "") != "" then [env.PATCH_ORG] else $scheduled end) as $selected
    | if ($known | unique | length) != ($known | length) then
        error("Duplicate provider choice")
      elif ($selected | type) != "array" or any($selected[]; . as $choice | ($known | index($choice)) == null) then
        error("Unknown patch provider selection")
      elif any($providers[]; (.targets | length) == 0 or
            ((.batch // "") as $batch | ["", "stable", "beta"] | index($batch)) == null or
            ((.batch // "") != "" and (.setup // "") != "")) then
        error("Invalid provider targets, batch or setup")
      elif ($providers | jobs | length) > 254 then
        error("Patch catalog exceeds the 254-job budget; consolidate targets before adding more")
      else
        ($providers | map(select(.choice as $choice | $selected | index($choice))) | jobs) as $jobs
        | emit("matrix"; {include: $jobs}), emit("has_jobs"; ($jobs | length > 0))
      end
' src/etc/providers.json)
printf '%s\n' "$output" >> "$GITHUB_OUTPUT"
matrix=$(printf '%s\n' "$output" | sed -n 's/^matrix=//p')
printf 'Planned %s patch jobs for %s isolated targets\n' \
    "$(printf '%s\n' "$matrix" | jq '.include | length')" \
    "$(printf '%s\n' "$matrix" | jq '[.include[].targets[]] | length')"
