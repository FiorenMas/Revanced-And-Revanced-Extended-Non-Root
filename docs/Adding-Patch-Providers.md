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

The `2. Check new patch` workflow polls enabled sources every six hours
(at 03:03, 09:03, 15:03 and 21:03 UTC). It also accepts an optional
`repository_dispatch` event of type `patch-release` from an authorized external
release notifier; the notifier must be configured separately and should only send
notifications for actual patch releases. Every trigger runs the same catalog
checks, without trusting event payloads to select builds.
Automatic checks and their builds are serialized; newer pending checks can
replace older pending checks, but a running build is not cancelled.
GitHub scheduling, runner queues, patch compatibility and APK availability
can delay publication beyond the scheduled interval. Missing or outdated APKs are
retried on subsequent checks, including after unsuccessful builds.

The scheduler fetches paginated source releases once per repository and the
shared `all` release's assets once per run. The planner retains the original
Stable/Beta batching: compatible single-app targets in groups of up to three;
other targets run separately with their required setup. Targets are isolated
on disk even within a batch. The planner checks the **entire catalog** against
254 patch jobs, reserving two jobs for the scheduled checker and planner.
GitHub's documented matrix limit is [256 jobs](https://docs.github.com/en/actions/reference/limits).

The **Validate patch configuration** workflow checks shell syntax, catalog fields,
manual choices, build script paths and the maximum matrix size without
patching APKs or calling release APIs. Full builds still depend on the external
patch bundles, tools and stock APK sources.

## TickTick stock input (BadFella)

For a selected patch bundle that advertises TickTick 8.3.2.0, the recipe can
use the ARM64-only XAPK verified by the [patch provider](https://github.com/XBadFellaX/BadFella-Patches/issues/22#issuecomment-7873755172).
Obtain it using the Download button on the [PureApps page](https://ticktickto-do-list.en.pureapps.com/android/download/).
Set the optional repository Actions secret `TICKTICK_STOCK_XAPK_URL` to a
runner-accessible HTTPS URL delivering that exact archive (not the HTML page).
Browser-generated URLs can expire; refresh the secret as needed. The recipe
checks the pinned SHA-256 before merging. If unavailable, it tries the pinned
[Uptodown archive](https://ticktick.en.uptodown.com/android/download/1253779612)
when its public download token is available, then the existing APKPure/APKMirror
sources. The 8.3.2.0 output must also have build code 8320 and the ARM64
`libmmkv.so`. Other versions continue to use the existing source selection.
Neither the secret nor a third-party page changes the selected bundle's
compatibility declarations.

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
