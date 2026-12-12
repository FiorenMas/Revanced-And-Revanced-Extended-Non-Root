# Maintaining patch providers

The build catalog (`src/etc/providers.json`) is the common source for manual
planning and scheduled release checks. Each entry describes a selectable provider
and channel, its build script, the script arguments and their app labels, and
(optionally) its scheduled release check.

```mermaid
flowchart TD
    A[Provider catalog] --> B[Scheduled release checker]
    A --> C[Manual or scheduled planner]
    B --> C
    C --> D[Bounded job matrix]
    D --> E[Isolated build targets]
    E --> F[Shared APK release]
```

## Add an app to an existing provider

1. Add the package's APKMirror source to `src/build/helper/apps.json` if it is
   not already present. Keep its source and version constraints specific to the app.
2. Create `src/patches/<selection-key>/include-patches`, `exclude-patches` and
   `exclusive` as needed, using one patch per line. Review the provider's existing
   options in `src/options/`.
3. Add a case or target to the existing provider's build script. For a normal
   APKMirror download, call the existing helpers directly. For example:

   ```bash
   get_patches_key "pinterest-browzomje"
   get_apk "com.pinterest" "pinterest" "apk" || exit 1
   patch "pinterest" "browzomje"
   ```

   `get_apk` detects compatible versions and accepts optional architecture, DPI
   and minimum Android arguments after the APK type. Keep necessary special
   version selection, split extraction and alternative download sources explicit. For channel-aware Morphe providers,
   `morphe_requirements <owner/repo>` downloads the CLI and selected patch release.
4. Update `targets` (argument to display label) in the applicable catalog entries.
   Use the empty string as an argument for a script that takes no argument.
   Update `check.assets` with the exact published filenames when the target is
   scheduled. Include each supported Beta variant; do not add unsupported ones.
5. Update download links and relevant FAQ entries. Stable and Beta APK naming
   conventions are intentionally preserved, including older filename layouts.

## Add or change a patch source

Add or edit its catalog entries and build script(s). A `check` entry contains the
repository, release mode (`patch-stable`, `patch-beta`, or legacy `latest`) and
APK filenames to compare. Omit `check` for manual-only build providers. Omit
unsupported providers entirely; adding patch selection files alone does not
activate automation.
For a stable Codeberg Morphe source, pass its full `https://codeberg.org/OWNER/REPO`
URL to `morphe_requirements` and use the same URL as `check.repo` with
`patch-stable`. Both paths use the public latest-release API and require a
published non-prerelease with a matching `.mpp` asset. The scheduled checker
also recognizes Forgejo attachment creation timestamps and skips unavailable
sources with a warning. The manual workflow's static `org` choice list must match
all catalog `choice` values, and does not need to change when adding an app to
an existing choice.

The scheduler fetches paginated source releases once per repository and the
shared `all` release's assets once per run. GitHub release metadata requests use
authenticated, bounded retries; incomplete paginated responses are discarded.
Morphe Stable and Beta use the same channel-aware resolver as their scheduled
checks, including every published architecture variant. The planner retains the original
Stable/Beta batching: compatible single-app targets in groups of up to three;
other targets run separately with their required setup. Targets are isolated
on disk even within a batch. Each publishing job uploads only its own APKs to
the shared `all` release. If parallel jobs race to create that release, a losing
job rechecks for the release before uploading. Existing release metadata is
left intact; upload failures still fail the job. The planner checks the **entire catalog** against
254 patch jobs, reserving two jobs for the scheduled checker and planner.
GitHub's documented matrix limit is [256 jobs](https://docs.github.com/en/actions/reference/limits).

The **Validate patch configuration** workflow checks shell syntax, catalog fields,
manual choices, build script paths and the maximum matrix size without
patching APKs or calling release APIs. Full builds still depend on the external
patch bundles, tools and stock APK sources.

Anddea Stable and Beta use the same channel-aware release resolver as the
scheduler, which checks every published architecture for both apps. The
bundle format determines which CLI is installed. For Anddea, the Reseam bundle uses `youtube-rve-anddea-reseam` and
`youtube-music-rve-anddea-reseam` selections and `src/options/anddea-reseam.json`.
These follow the bundle defaults, including its branding patch. The original
selection keys and `anddea.json` remain available for the MPP format. Reseam
options, when present as `<provider>-reseam.json`, take precedence over the
shared provider options without changing APK filenames.

17TRACK's exact-version Aptoide fallback compares the verified signing identity
of every downloaded APK with the original APKMirror base APK. For rotated keys,
both V3.0 and V3.1 certificates and their SDK ranges must match; a source stamp
alone is not a signing identity. If verification or matching fails, the existing
same-series APKMirror fallback remains available for strict patching. All
17TRACK download paths must retain the published Universal ABI coverage;
verification reports the actual package/version or missing ABI. The Aptoide
split set is checked for the required native libraries before merging, and the
merged APK is independently verified again. Each verified
candidate is patched strictly before advancing, so a failed patch or missing
output does not prevent trying the remaining candidates or saved fallback.

Adobe Acrobat may have a build suffix in its advertised version that APKMirror
omits from the release title. Its lookup can use the shortened release title,
with a full-title retry, but the downloaded APK must match the original version,
package and ARM64 ABI. TickTick likewise verifies each advertised candidate
before strict patching rather than treating a nonempty download as sufficient.
An unsuccessful patch or missing output advances to the next advertised version.

MightyMich tries the selected release's advertised WhatsApp versions newest
first and falls back only after a download, verification or strict patch failure.
The stock APK must contain ARM64 libraries, and each attempt must produce a
nonempty output. No release-specific version exception is needed; all selections
remain unchanged.
Network Analyzer retries the full APKMirror lookup for the selected version and
verifies the resulting package and version before patching. It does not silently
switch to another app version or publish an APK after a failed download.

Download sessions use the user-agent and cookies returned by the same download
service; direct downloads without session metadata use wget's default user-agent.
The download helpers require both successful transfer and archive magic before
continuing. APKMirror architecture filters match whole tokens (so x86 does
not match x86_64). Extraction and merging must succeed before a stock APK
is used; an APK-only fallback cannot satisfy an architecture-specific split
request. Morphe/Reseam must produce a fresh APK archive before reporting
success. The APKMirror upload-page search matches numeric version boundaries
instead of arbitrary substrings. A confirmed missing release URL is not requested
again during the same lookup, and an already fetched uploads page is reused.
FlareSolverr starts with a longer challenge budget and increases it on bounded
retries; the HTTP timeout stays above the challenge budget. Transient service
errors remain visible in logs, and CloudflareBypass remains the fallback.

Provider warnings about unsupported features, missing localizations, or internal
patch injections are not fixed by changing the repository's version selection or
silently excluding patches. Report them to the patch provider with the relevant
bundle and stock APK version; a successful build does not establish that every
optional feature works on-device.

Moovit's Google Maps restoration needs a maintainer-provided Maps API key for
custom key injection. The default configuration does not provide one; the
provider warns that map tiles may remain blank. Do not commit an API key or
claim that successful patching verifies map rendering.

## Update the README download catalog

Keep each app in its own `<details>` panel, with an explicit anchor in its visible
summary and the original app link inside. Copy an existing panel for a new app.
Keep provider links (standalone bold Markdown links or `####` headings),
release-channel labels, APK links and any compatibility notes within that panel.
The generator automatically groups multiple top-level providers into collapsible
panels and leaves single-provider apps expanded within their app panel. Keep
Outdated patches and Lite sections separate as before. Add new architecture links to the corresponding channel
list item; the generator refreshes its Obtainium badge using the documented
filenames. For a new download block, use the same list format without a badge;
the generator adds it. Keep Stable, Beta and other editions separate.

The jump index retains the original app badges in the compact `flat-square`
style. Popular and other app badges stay visible, and A–Z letter links jump to the
first listed app for that letter. The
generator updates the counts and return links automatically. For a new app,
optionally add a branded badge to `APP_BADGES` in the generator; otherwise it
uses the existing generic app pictogram.

Regenerate the compact jump index and download list after editing:

```bash
python3 src/etc/generate_readme.py --output README.md
python3 src/etc/generate_readme.py --check
```

Use the default repository when preparing upstream contributions so Obtainium
imports continue to target the published upstream APKs.
