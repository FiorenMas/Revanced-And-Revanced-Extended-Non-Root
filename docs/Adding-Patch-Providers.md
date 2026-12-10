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
shared `all` release's assets once per run. The planner retains the original
Stable/Beta batching: compatible single-app targets in groups of up to three;
other targets run separately with their required setup. Targets are isolated
on disk even within a batch. The planner checks the **entire catalog** against
254 patch jobs, reserving two jobs for the scheduled checker and planner.
GitHub's documented matrix limit is [256 jobs](https://docs.github.com/en/actions/reference/limits).

Scheduled checks should list every published APK variant for each enabled
channel, not just a representative asset. Use the exact filenames emitted by
the recipe, including historical Stable and Beta suffix placement.

The shared batch runner logs each target's status, duration and APK count. A
failed target's outputs are discarded; successful isolated targets in the same
job can still publish. Morphe and Reseam patch errors are treated as failures,
even when a CLI reports success after leaving out a failed patch. Do not disable
an upstream patch merely to obtain a successful build; report its failure to
the patch provider. The shared release action also fails if an upload cannot be
completed. Download-service readiness and retries are logged separately from
patch failures. Probe each download service at its own health endpoint (the
CloudflareBypass root route requires request headers; use `/browsers`).
If a provider advertises multiple compatible versions, a recipe may retry those
versions in descending order after a download or strict patch failure. Verify the
stock package and version, discard failed output, and keep the same patch selection
for every attempt. Do not guess unsupported versions or publish partial patches.

The **Validate patch configuration** workflow checks shell syntax, catalog fields,
manual choices, build script paths and the maximum matrix size without
patching APKs or calling release APIs. Full builds still depend on the external
patch bundles, tools and stock APK sources.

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
