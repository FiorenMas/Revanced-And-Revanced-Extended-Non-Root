#!/bin/sh
# Select patch providers and expand only requested build targets.
set -eu

if [ "$#" -ne 1 ] || { [ "$1" != scheduled ] && [ "$1" != manual ]; }; then
    echo "Usage: patch-matrix.sh scheduled|manual" >&2
    exit 1
fi

# One jq invocation handles JSON parsing, validation, batching and output.
# Provider rows: choice|script|arguments|check step IDs|batch|setup|display name|app labels.
# App labels follow the argument order, with one label per build target.
# Empty check lists are manual-only; empty arguments mean no script argument.
jq -Rrse --arg mode "$1" '
    def emit($name; $value): "\($name)=\($value | tojson)";
    def batches($channel):
        map(select(.batch == $channel))
        | [range(0; length; 3) as $i | .[$i:$i+3]
           | {name: (map(.app + " - " + .label) | join("; ")), setup: "", targets: map(.target)}];

    split("\n") | map(select(length > 0) | split("|")
        | {org: .[0], script: .[1], args: (.[2] | if . == "" then [""] else split(",") end),
           checks: (.[3] | if . == "" then [] else split(",") end),
           batch: .[4], setup: .[5], label: .[6], apps: (.[7] | split(";"))}) as $providers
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
             | . as $provider
             | if ($provider.apps | length) != ($provider.args | length) then
                 error("App labels do not match build targets for " + $provider.org)
               else
                 $provider.args | to_entries[] as $entry
                 | {label: $provider.label, batch: $provider.batch, setup: $provider.setup,
                    app: $provider.apps[$entry.key],
                    target: {script: $provider.script, arg: $entry.value}}
               end] as $targets
            | ([$targets[] | select(.batch == "")
                | {name: (.app + " - " + .label), setup, targets: [.target]}]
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
Morphe|morphe.sh|1,2,3|check-morphe|||Morphe Stable|YouTube;Reddit;YouTube Music
Morphe Beta|morphe-beta.sh|1,2,3|check-morphe-beta||experimental|Morphe Beta|YouTube;Reddit;YouTube Music
Reseam|reseam.sh|1,2,3,4,5,6,7|check-reseam|||Reseam Stable|YouTube + YouTube Music;Reddit + Twitter;TikTok + Instagram;Twitch + Discord;Pinterest + Threads;Telegram;Messenger
Reseam Beta|reseam-beta.sh|1,2,3,4,5,6,7|check-reseam-beta|||Reseam Beta|YouTube + YouTube Music;Reddit + Twitter;TikTok + Instagram;Twitch + Discord;Pinterest + Threads;Telegram;Messenger
DeRevanced|DeRevanced.sh|1,2,3,4,5,6,7,8,9,10|check-derv|||DeRevanced Stable|Google Photos;Messenger + Facebook;Pixiv + Twitch;Tumblr + SoundCloud;RAR;Photomath;Proton Mail + Threads;Viber;Google Recorder;TikTok + TikTok Asia
DeRevanced Beta|DeRevanced-beta.sh|1,2,3,4,5,6,7,8,9,10|check-derv-beta|||DeRevanced Beta|Google Photos;Messenger + Facebook;Pixiv + Twitch;Tumblr + SoundCloud;RAR;Photomath;Proton Mail + Threads;Viber;Google Recorder;TikTok + TikTok Asia
RVX-lavinhoque33|lavinhoque33.sh|1,2|check-lavinhoque33-youtube,check-lavinhoque33-youtube-music|||RVX (lavinhoque33) Stable|YouTube;YouTube Music
RVX-lavinhoque33 Beta|lavinhoque33-beta.sh|1,2|check-lavinhoque33-youtube-beta,check-lavinhoque33-youtube-music-beta|||RVX (lavinhoque33) Beta|YouTube;YouTube Music
RVE-anddea-stable|Anddea-Revanced-Extended.sh|1,2|check-rve-anddea-stable|||RVE (Anddea) Stable|YouTube;YouTube Music
RVE-anddea-beta|Anddea-Revanced-Extended-Beta.sh|1,2|check-rve-anddea-beta|||RVE (Anddea) Beta|YouTube;YouTube Music
Twitter Piko Stable|Piko.sh|1,2|check-twitter-piko-stable||piko|Piko Stable|Twitter;Instagram
Twitter Piko Beta|Piko-Beta.sh|1,2|check-twitter-piko-beta||piko|Piko Beta|Twitter;Instagram
HushFacebook|HushFacebook.sh||check-hushfacebook|stable||HushFacebook Stable|Facebook
HushFacebook Beta|HushFacebook-beta.sh||check-hushfacebook-beta|beta||HushFacebook Beta|Facebook
hoo-dles|hoo-dles.sh|1,2,3,4,5||||hoo-dles Stable|Prime Video + AdGuard;Duolingo + Proton VPN;Smart Launcher + SoundCloud;Solid Explorer + WPS Office;CamScanner
hoo-dles Beta|hoo-dles-beta.sh|1,2,3,4,5||||hoo-dles Beta|Prime Video + AdGuard;Duolingo + Proton VPN;Smart Launcher + SoundCloud;Solid Explorer + WPS Office;CamScanner
bufferk|bufferk.sh|1,2|check-bufferk|||bufferk Stable|Brave Browser;Truecaller
bufferk Beta|bufferk-beta.sh|1,2|check-bufferk-beta|||bufferk Beta|Brave Browser;Truecaller
heval99|heval99.sh|truecaller,shazam,fx-file-explorer|check-heval99,check-shazam-heval99,check-fx-file-explorer-heval99|||Heval99 Stable|Truecaller;Shazam;FX File Explorer
heval99 Beta|heval99-beta.sh|truecaller,shazam,fx-file-explorer|check-heval99-beta,check-shazam-heval99-beta,check-fx-file-explorer-heval99-beta|||Heval99 Beta|Truecaller;Shazam;FX File Explorer
arandomhooman|arandomhooman.sh|1,2|check-arandomhooman|||arandomhooman Stable|Twitch + Tumblr;Battery Guru
arandomhooman Beta|arandomhooman-beta.sh|1,2|check-arandomhooman-beta|||arandomhooman Beta|Twitch + Tumblr;Battery Guru
icysymmetra|icysymmetra.sh||check-icysymmetra|stable||icysymmetra Stable|TikTok
icysymmetra Beta|icysymmetra-beta.sh||check-icysymmetra-beta|beta||icysymmetra Beta|TikTok
hxreborn|hxreborn.sh|aliexpress,network-analyzer,showly|check-hxreborn,check-network-analyzer-hxreborn,check-showly-hxreborn|||hxreborn Stable|AliExpress;Network Analyzer;Showly
hxreborn Beta|hxreborn-beta.sh|aliexpress,network-analyzer,showly|check-hxreborn-beta,check-network-analyzer-hxreborn-beta,check-showly-hxreborn-beta|||hxreborn Beta|AliExpress;Network Analyzer;Showly
browzomje|browzomje.sh||check-browzomje|stable||browzomje Stable|Pinterest
browzomje Beta|browzomje-beta.sh||check-browzomje-beta|beta||browzomje Beta|Pinterest
MightyMich|mightymich.sh||check-mightymich|stable||MightyMich Stable|WhatsApp
MightyMich Beta|mightymich-beta.sh||check-mightymich-beta|beta||MightyMich Beta|WhatsApp
Venus|venus.sh||check-venus|stable||Venus Stable|Discord
Venus Beta|venus-beta.sh||check-venus-beta|beta||Venus Beta|Discord
Bettercord|bettercord.sh||check-bettercord|stable||Bettercord Stable|Discord
Bettercord Beta|bettercord-beta.sh||check-bettercord-beta|beta||Bettercord Beta|Discord
docbt|docbt.sh||check-docbt|stable||docbt Stable|Google News
docbt Beta|docbt-beta.sh||check-docbt-beta|beta||docbt Beta|Google News
rushiranpise|rushiranpise.sh|1,2,3,4,5|check-rushiranpise,check-adobe-acrobat-rushiranpise||rushiranpise|rushiranpise Stable|Waze + AdGuard;Psiphon + Proton VPN;Windscribe;Amazon Shopping;Adobe Acrobat
rushiranpise Beta|rushiranpise-beta.sh|1,2,3,4,5|check-rushiranpise-beta,check-adobe-acrobat-rushiranpise-beta||rushiranpise|rushiranpise Beta|Waze + AdGuard;Psiphon + Proton VPN;Windscribe;Amazon Shopping;Adobe Acrobat
Dropped Patches - indrastorms|Dropped-Patches-Revanced.sh|||||Dropped Patches (indrastorms)|Tasker + Nova Launcher + FX File Explorer
BadFella|badfella.sh||check-ticktick-badfella|stable||BadFella Stable|TickTick
BadFella Beta|badfella-beta.sh||check-ticktick-badfella-beta|beta||BadFella Beta|TickTick
jagjordi|jagjordi.sh||check-flightradar24-jagjordi|stable||jagjordi Stable|Flightradar24
jagjordi Beta|jagjordi-beta.sh||check-flightradar24-jagjordi-beta|beta||jagjordi Beta|Flightradar24
amfakh|amfakh.sh||check-smart-life-amfakh|stable||amfakh Stable|Smart Life
amfakh Beta|amfakh-beta.sh||check-smart-life-amfakh-beta|beta||amfakh Beta|Smart Life
rimixyz|rimixyz.sh||check-17track-rimixyz|||rimixyz Stable|17TRACK
rimixyz Beta|rimixyz-beta.sh||check-17track-rimixyz-beta|||rimixyz Beta|17TRACK
hyzor|hyzor.sh||check-nova-launcher-hyzor|stable||hyzor Stable|Nova Launcher
hyzor Beta|hyzor-beta.sh||check-nova-launcher-hyzor-beta|beta||hyzor Beta|Nova Launcher
hyzor Trakt|hyzor.sh|trakt|check-trakt-hyzor|stable||hyzor Trakt Stable|Trakt
hyzor Trakt Beta|hyzor-beta.sh|trakt|check-trakt-hyzor-beta|beta||hyzor Trakt Beta|Trakt
gearhead|gearhead.sh||check-android-auto-gearhead|stable||Android Auto (gearhead) Stable|Android Auto
gearhead Beta|gearhead-beta.sh||check-android-auto-gearhead-beta|beta||Android Auto (gearhead) Beta|Android Auto
forsigh|waze-forsigh.sh||check-waze-forsigh|stable||Waze (Forsigh) Stable|Waze
heval99 CamScanner Beta|heval99-beta.sh|camscanner|check-camscanner-heval99-beta|beta||CamScanner (heval99) Beta|CamScanner
PROVIDERS
