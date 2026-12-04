#!/bin/sh
# Select patch providers and expand only requested build targets.
set -eu

if [ "$#" -ne 1 ] || { [ "$1" != scheduled ] && [ "$1" != manual ]; }; then
    echo "Usage: patch-matrix.sh scheduled|manual" >&2
    exit 1
fi

# One jq invocation handles JSON parsing, validation, batching and output.
# Provider rows: choice|script|arguments|check step IDs|batch|setup.
# Empty check lists are manual-only; empty arguments mean no script argument.
jq -Rrse --arg mode "$1" '
    def emit($name; $value): "\($name)=\($value | tojson)";
    def batches($channel):
        map(select(.batch == $channel))
        | [range(0; length; 3) as $i | .[$i:$i+3]
           | {name: (map(.org) | join(", ")), setup: "", targets: map(.target)}];

    split("\n") | map(select(length > 0) | split("|")
        | {org: .[0], script: .[1], args: (.[2] | if . == "" then [""] else split(",") end),
           checks: (.[3] | if . == "" then [] else split(",") end),
           batch: .[4], setup: .[5]}) as $providers
    | if $mode == "scheduled" then
        (env.CHECK_STEPS | fromjson) as $checks
        | emit("orgs"; [$providers[] | select(any(.checks[];
            $checks[.].outputs.new_patch == "1")) | .org])
      else
        (env.PATCH_ORGS | if . == "" then "[]" else . end | fromjson)
        | (if env.PATCH_ORG != "" then [env.PATCH_ORG] else . end) as $selected
        | ($providers | map(.org)) as $known
        | if ($selected | type) != "array" or
             any($selected[]; . as $org | type != "string" or ($known | index($org)) == null) then
            error("Unknown patch provider selection")
          else
            [$providers[] | select(.org as $org | $selected | index($org))
             | . as $provider | .args[]
             | {org: $provider.org, batch: $provider.batch, setup: $provider.setup,
                target: {script: $provider.script, arg: .}}] as $targets
            | ([$targets[] | select(.batch == "")
                | {name: (.org + (if .target.arg == "" then "" else " " + .target.arg end)),
                   setup, targets: [.target]}]
               + ($targets | batches("stable")) + ($targets | batches("beta"))) as $jobs
            # Reserve room for the CI check and reusable workflow planning jobs.
            | if ($jobs | length) > 254 then
                error("Patch matrix exceeds the workflow job budget; consolidate targets")
              else
                emit("matrix"; {include: $jobs}), emit("has_jobs"; ($jobs | length > 0))
              end
          end
      end
' <<'PROVIDERS' >> "${GITHUB_OUTPUT}"
Morphe|morphe.sh|1,2,3|check-morphe||
Morphe Beta|morphe-beta.sh|1,2,3|check-morphe-beta||experimental
Reseam|reseam.sh|1,2,3,4,5,6|check-reseam||
Reseam Beta|reseam-beta.sh|1,2,3,4,5,6|check-reseam-beta||
DeRevanced|DeRevanced.sh|1,2,3,4,5,6,7,8,9,10|check-derv||
DeRevanced Beta|DeRevanced-beta.sh|1,2,3,4,5,6,7,8,9,10|check-derv-beta||
RVX-lavinhoque33|lavinhoque33.sh|1,2|check-lavinhoque33-youtube,check-lavinhoque33-youtube-music||
RVX-lavinhoque33 Beta|lavinhoque33-beta.sh|1,2|check-lavinhoque33-youtube-beta,check-lavinhoque33-youtube-music-beta||
RVE-anddea-stable|Anddea-Revanced-Extended.sh|1,2|check-rve-anddea-stable||
RVE-anddea-beta|Anddea-Revanced-Extended-Beta.sh|1,2|check-rve-anddea-beta||
Twitter Piko Stable|Piko.sh|1,2|check-twitter-piko-stable||piko
Twitter Piko Beta|Piko-Beta.sh|1,2|check-twitter-piko-beta||piko
HushFacebook|HushFacebook.sh||check-hushfacebook|stable|
HushFacebook Beta|HushFacebook-beta.sh||check-hushfacebook-beta|beta|
hoo-dles|hoo-dles.sh|1,2,3,4,5|||
hoo-dles Beta|hoo-dles-beta.sh|1,2,3,4,5|||
bufferk|bufferk.sh|1,2|check-bufferk||
bufferk Beta|bufferk-beta.sh|1,2|check-bufferk-beta||
heval99|heval99.sh|truecaller,shazam,fx-file-explorer|check-heval99,check-shazam-heval99,check-fx-file-explorer-heval99||
heval99 Beta|heval99-beta.sh|truecaller,shazam,fx-file-explorer|check-heval99-beta,check-shazam-heval99-beta,check-fx-file-explorer-heval99-beta||
arandomhooman|arandomhooman.sh|1,2|check-arandomhooman||
arandomhooman Beta|arandomhooman-beta.sh|1,2|check-arandomhooman-beta||
icysymmetra|icysymmetra.sh||check-icysymmetra|stable|
icysymmetra Beta|icysymmetra-beta.sh||check-icysymmetra-beta|beta|
hxreborn|hxreborn.sh|aliexpress,network-analyzer,showly|check-hxreborn,check-network-analyzer-hxreborn,check-showly-hxreborn||
hxreborn Beta|hxreborn-beta.sh|aliexpress,network-analyzer,showly|check-hxreborn-beta,check-network-analyzer-hxreborn-beta,check-showly-hxreborn-beta||
browzomje|browzomje.sh||check-browzomje|stable|
browzomje Beta|browzomje-beta.sh||check-browzomje-beta|beta|
MightyMich|mightymich.sh||check-mightymich|stable|
MightyMich Beta|mightymich-beta.sh||check-mightymich-beta|beta|
Venus|venus.sh||check-venus|stable|
Venus Beta|venus-beta.sh||check-venus-beta|beta|
Bettercord|bettercord.sh||check-bettercord|stable|
Bettercord Beta|bettercord-beta.sh||check-bettercord-beta|beta|
docbt|docbt.sh||check-docbt|stable|
docbt Beta|docbt-beta.sh||check-docbt-beta|beta|
rushiranpise|rushiranpise.sh|1,2,3,4,5|check-rushiranpise,check-adobe-acrobat-rushiranpise||rushiranpise
rushiranpise Beta|rushiranpise-beta.sh|1,2,3,4,5|check-rushiranpise-beta,check-adobe-acrobat-rushiranpise-beta||rushiranpise
Dropped Patches - indrastorms|Dropped-Patches-Revanced.sh||||
BadFella|badfella.sh||check-ticktick-badfella|stable|
BadFella Beta|badfella-beta.sh||check-ticktick-badfella-beta|beta|
jagjordi|jagjordi.sh||check-flightradar24-jagjordi|stable|
jagjordi Beta|jagjordi-beta.sh||check-flightradar24-jagjordi-beta|beta|
amfakh|amfakh.sh||check-smart-life-amfakh|stable|
amfakh Beta|amfakh-beta.sh||check-smart-life-amfakh-beta|beta|
rimixyz|rimixyz.sh||check-17track-rimixyz|stable|
rimixyz Beta|rimixyz-beta.sh||check-17track-rimixyz-beta|beta|
hyzor|hyzor.sh||check-nova-launcher-hyzor|stable|
hyzor Beta|hyzor-beta.sh||check-nova-launcher-hyzor-beta|beta|
PROVIDERS
