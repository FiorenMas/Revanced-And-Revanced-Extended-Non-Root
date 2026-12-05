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
   APKMirror download, use `patch_app <selection-key> <options-key> <package>
   <apk-name> <type> [architecture] [dpi] [minimum-android]`. For example, an
   existing provider uses:

   ```bash
   patch_app "pinterest-browzomje" "browzomje" "com.pinterest" "pinterest" "apk"
   ```

   Keep special version detection, split extraction and alternative download
   sources explicit in the build script. For channel-aware Morphe providers,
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
activate automation. The manual workflow's static `org` choice list must match
all catalog `choice` values, and does not need to change when adding an app to
an existing choice.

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
