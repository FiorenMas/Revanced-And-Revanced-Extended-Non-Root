# Contributor and AI agent guide

## Project scope

This repository automates building and publishing non-root Android APKs using
external patch sources. It does not maintain the patch implementations. Read
[README.md](README.md), the [FAQ](docs/Frequently%20Asked%20Questions.md), and
[the provider maintenance guide](docs/Adding-Patch-Providers.md) before editing.
Use the existing app/provider integration as the reference, not a guessed
upstream API, patch name, package name, version or download URL.

## Repository map

- `.github/workflows/ci.yml` and `src/etc/ci.sh`: scheduled release checks.
- `src/etc/providers.json`: catalog of manual choices, channel, target arguments,
  job labels, setup, batching and scheduled APK checks.
- `.github/workflows/manual-patch.yml` and `src/etc/patch-matrix.sh`: manual and
  scheduled matrix planning. Keep the static dropdown synchronized with the catalog.
- `src/build/*.sh`: provider recipes; `src/build/utils.sh` holds shared helpers;
  `src/etc/patch-release.sh` resolves patch releases for builds and checks.
- `src/build/patch-batch.sh` and `.github/actions/`: isolated target execution,
  tool setup and release publishing.
- `src/build/helper/apps.json`: stock APK sources and download constraints.
- `src/patches/` and `src/options/`: patch selections and provider options.
- `README.md` and `docs/`: public download links, supported variants and usage.

## Changes to providers or apps

- Prefer a small change to an existing recipe. Call `get_patches_key`, `get_apk`
  and `patch` directly; `get_apk` detects compatible versions. Keep necessary
  special version selection, split extraction and alternative sources explicit.
  Use `morphe_requirements` only for compatible providers.
- Verify the upstream patch release assets and supported package/version before
  enabling automation. Do not enable unsupported legacy formats, disabled checks
  or manual-only sources just because configuration files exist.
- Keep stable and beta release selection separate. Preserve exact published APK
  names (including historical beta suffix placement), architecture, package,
  signing configuration, patch selection keys and case-sensitive paths.
- Match each catalog target argument to its recipe; keep beta wrappers in sync.
  Include all supported scheduled beta asset names and preserve stable checks.
  Do not batch targets requiring custom setup; keep the full matrix at most 254
  patch jobs and each batch at most three isolated targets.
- Update package sources, patch selections, options, catalog, dropdown and docs
  as applicable. Do not overwrite newer upstream additions while resolving conflicts.

## Validation and pull requests

From the repository root on Linux or a Bash environment with `jq`, run these
non-building checks when changing scripts, workflows or the catalog:

```bash
for script in src/build/*.sh src/etc/*.sh; do
    bash -n "$script" || exit 1
done
sh -n src/etc/patch-matrix.sh
bash src/etc/validate-catalog.sh
git diff --check
```

Do not source `src/build/utils.sh` for syntax checks: it downloads tools on load.
Do not launch APK builds, release workflows or publish artifacts without explicit
permission. Never commit credentials, tokens, downloaded APKs or generated tools.
Keep unrelated formatting and generated README churn out of the diff. Preserve
LF line endings for shell scripts and workflows.

Use a focused branch and a descriptive commit/PR title consistent with recent
history (for example, `feat(provider): ...` or `fix(ci): ...`). In the PR body,
explain the problem, changes, compatibility impact and validation actually run;
state what was not verified. Do not claim successful builds from syntax checks.
