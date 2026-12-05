#!/bin/sh
set -eu

config=src/etc/patch-providers.json
: "${GITHUB_OUTPUT:?}"

jq -nr \
    --arg patch_org "${PATCH_ORG:-}" \
    --arg patch_orgs "${PATCH_ORGS:-[]}" \
    --slurpfile config "$config" '
    def emit($name; $value): "\($name)=\($value | tojson)";
    def channel_name($channel):
        if $channel == "stable" then "Stable"
        elif $channel == "beta" then "Beta"
        else "Manual" end;
    def expand($providers):
        [$providers[] as $provider
            | $provider.channels | to_entries[] as $channel
            | $channel.value[] as $choice
            | ($choice.label // if $channel.key == "beta"
                then $provider.name + " Beta" else $provider.name end) as $label
            | ($choice.script // if $channel.key == "beta"
                then ($provider.betaScript // ($provider.script | sub("\\.sh$"; "-beta.sh")))
                else $provider.script end) as $script
            | {
                label: $label,
                provider: $provider.name,
                channel: $channel.key,
                batch: ($choice.batch // $provider.batch // false),
                setup: ($choice.setup // $provider.setup // ""),
                targets: [($choice.targets // $provider.targets)[] | {
                    script: $script,
                    arg: .arg,
                    apps: .apps
                }]
            }
        ];
    def batches($targets; $channel):
        [$targets[] | select(.batch and .channel == $channel)] as $items
        | [range(0; ($items | length); 3) as $i
            | $items[$i:$i+3]
            | {
                name: (channel_name($channel) + " | "
                    + (map(.app + " (" + .provider + ")") | join("; "))),
                setup: "",
                targets: map(.target)
            }
        ];

    ($config[0].providers) as $providers
    | expand($providers) as $choices
    | ($choices | map(.label)) as $known
    | (if $patch_org != "" then [$patch_org] else ($patch_orgs | fromjson) end) as $selected
    | if ($known | length) != ($known | unique | length) then
        error("Duplicate patch choice labels in patch-providers.json")
      elif ($selected | type) != "array" or
           any($selected[]; . as $item | ($item | type) != "string" or ($known | index($item)) == null) then
        error("Unknown patch provider selection")
      elif any($choices[]; (.targets | type) != "array" or (.targets | length) == 0
          or any(.targets[]; (.arg | type) != "string" or (.apps | type) != "array"
              or (.apps | length) == 0)) then
        error("Every choice must define build targets with an argument and app names")
      elif any($choices[]; .batch and (.targets | length) != 1) then
        error("Batched choices must define exactly one target")
      else
        [$choices[] as $choice
            | select($selected | index($choice.label))
            | $choice.targets[] as $target
            | {
                app: ($target.apps | sort | join(", ")),
                provider: $choice.provider,
                channel: $choice.channel,
                batch: $choice.batch,
                setup: $choice.setup,
                target: {script: $target.script, arg: $target.arg}
            }
        ] as $targets
        | ([$targets[] | select(.batch | not)
            | {name: (channel_name(.channel) + " | " + .app + " (" + .provider + ")"),
               setup: .setup, targets: [.target]}]
           + batches($targets; "stable")
           + batches($targets; "beta")) as $jobs
        # Reserve two workflow jobs for scheduled checking and matrix planning.
        | if ($jobs | length) > 254 then
            error("Patch matrix exceeds the 256-job workflow limit; maximum patch jobs: 254")
          else
            emit("matrix"; {include: $jobs}),
            emit("has_jobs"; ($jobs | length > 0)),
            emit("job_count"; ($jobs | length))
          end
      end
' | tee -a "$GITHUB_OUTPUT"
