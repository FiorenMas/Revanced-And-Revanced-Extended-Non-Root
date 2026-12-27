<h1 align="center">
  <br>
      Frequently Asked Questions
  <br>
</h1>

### Q: I'm facing a playback issue (Video stop loading after start 10-30s). How can I fix it?

The issue might be that your Android OS is preventing MicroG (GMS Core) from running in the background. Follow these instructions to resolve the problem.

[https://dontkillmyapp.com/](https://dontkillmyapp.com/)

---

### Q: Which MicroG package do I need?

Morphe MicroG 8.0 (formerly MicroG RE) uses `app.morphe.android.gms` instead of `app.revanced.android.gms`. Morphe YouTube and YouTube Music builds using [patches v2.8.0-dev.5](https://github.com/MorpheApp/morphe-patches/releases/tag/v2.8.0-dev.5) or newer require the new package. At the time of the change, both MicroG 8.0 and these patches are pre-releases; older Stable builds and other patch providers may still require the legacy package.

1. Check the patch provider and version used by your installed app. Download the matching MicroG version from the [README](../README.md#morphe-microg).
2. When updating to a build that requires the new package, install Morphe MicroG 8.0 or newer. It can import existing MicroG accounts from the legacy installation.
3. Confirm that your patched apps can still sign in and work. Do not remove legacy MicroG while any app still depends on `app.revanced.android.gms`; the two packages can coexist.

See the upstream [MicroG package rename](https://github.com/MorpheApp/MicroG-RE/pull/445) and [GmsCore support change](https://github.com/MorpheApp/morphe-patches/pull/6876) for details.

---

### Q: How do I use this repository for patching my own app?

You should [fork](https://github.com/FiorenMas/Revanced-And-Revanced-Extended-Non-Root/fork) the repository, and then go to the `Action` tab
![Click Action](../docs/image/FAQ/patching-app-1.png)

Click "I understand my workflows, go ahead and enable them"
![Click "I understand my workflows, go ahead and enable them"](../docs/image/FAQ/patching-app-2.png)

Follow these steps to run the workflow for Manual Patch apps!
![](../docs/image/FAQ/patching-app-3.png)

For YouTube and YouTube Music using lavinhoque33's ReVanced Extended patches, select `RVX-lavinhoque33` in the `1. Manual Patch` workflow.

For AliExpress, Network Analyzer, Showly and TradingView using hxreborn's Morphe patches, select `hxreborn` in the `1. Manual Patch` workflow.

For Moovit using kveld9 patches, select `kveld9 Moovit`. It uses stable Codeberg releases and is also checked automatically by the scheduled workflow.

For Gmail using bearinmindcat patches, select `bearinmindcat Gmail`. The build uses the source's default patch selections; the optional Add microG-RE support patch remains disabled by default and can be enabled in the selection's `include-patches` file.

For the additional Stable providers, select `HushMessenger`, `HushTumblr`, `HushThreads`, `Piko IG Lite`, `Prathxm Chess.com` or `bufferk Medium`. All six are scheduled. Medium uses APKPure with an APKMirror fallback for the detected compatible version; the other five use the existing APKMirror compatible-version downloader. Existing HushFacebook build choices are unchanged.

For 17TRACK and Nova Launcher using rimixyz and hyzor patches, select `rimixyz` or `hyzor`, respectively. Both have separate `Beta` choices.

For Trakt using hyzor patches, select `hyzor Trakt` or `hyzor Trakt Beta`.

For Waze using Forsigh patches, select `forsigh`. This is an additional stable build alongside the existing rushiranpise Waze builds. The Forsigh beta currently targets Waze 5.29.0.0, which is not yet available from the configured APKMirror source, so it is not an automated build choice.

For CamScanner using Heval Morphe Patches, select `heval99 CamScanner Beta`. CamScanner is currently present in the Heval pre-release bundle only. This recipe downloads the compatible stock version directly from APKPure.
For Google Photos using Kasimeka or KazeXor Morphe patches, select `Kasimeka Google Photos` or `KazeXor Google Photos`. To use KazeXor pre-release patches, select `KazeXor Google Photos Beta`. Kasimeka remains Stable-only because its release repository currently does not publish pre-releases. These builds use APKMirror to retrieve the compatible stock version detected from the selected patch bundle.

For Truecaller, Shazam and FX File Explorer using Heval Morphe Patches, select `heval99` in the `1. Manual Patch` workflow.

For WhatsApp using MightyMich patches, select `MightyMich` in the `1. Manual Patch` workflow.

For TickTick, Adobe Acrobat and Smart Life, select `BadFella`, `rushiranpise` or `amfakh`, respectively. Each of these also has a separate `Beta` option. Flightradar24 is available through `rushiforai Flightradar24` (stable) and the existing `jagjordi` Stable/Beta choices.

For the providers with a separate `Beta` option, choose it to build with the newest published patch release (stable or pre-release). The original option builds only with stable patches. Beta APK filenames and download links are separate, but the installed package name may be the same.

Single-app providers may share a scheduled runner in small Stable or Beta batches. Only providers with a missing or outdated APK are selected, and their build files remain isolated. Manual choices still build just the selected provider and channel.

The scheduled workflow also checks each enabled Beta APK filename. If any variant is missing or older than the selected patch release, the corresponding Beta workflow runs again. Providers that are disabled or use unsupported legacy patch formats are not automatically enabled.

And then go to Readme click download your patched apps!

For adding or maintaining automated build providers and app targets, see the [provider maintenance guide](Adding-Patch-Providers.md).

---

### Q: Why does the heval99 Truecaller APK fail to install with `INSTALL_FAILED_OLDER_SDK`?

Truecaller can publish variants of the same app version with different minimum Android versions. An APK requiring API 32 (Android 12L) cannot be installed on Android 11 (API 30), even if the CPU architecture matches. The heval99 Stable and Beta recipes select an Android 11-compatible stock variant of the version required by the patch bundle, if available, rather than selecting an Android 12L+ variant or lowering its manifest requirement. Existing release APKs need to be rebuilt for this change to take effect. Installation and runtime compatibility also depend on the selected stock APK and patches.

---

### Q: I want to use custom patches for patching my apps. How can I do it?

You should open the folder `Revanced-And-Revanced-Extended-Non-Root/src/patches/`. It contains a lot of folders that are named after the apps you’re patching. Each folder has two files: exclude-patches and include-patches. Edit these files with the patches you like, putting one patch per line, following the patches list here:

* For Google Photos using Loki Patches: https://github.com/lokesh-sparrow/loki-patches
* For Google Photos using Kasimeka Morphe Patches: https://github.com/kasimeka/morphe-patches
* For Google Photos using KazeXor Morphe Patches: https://github.com/k4z3x0r/kazexor-patches
* For Flightradar24 using rushiforai: https://github.com/rushiforai/morphe-patches
* For Gmail using bearinmindcat: https://github.com/bearinmindcat/morphe-patches
* For 17TRACK using rimixyz: https://github.com/rimixyz/morphe-patches
* For Trakt using hyzor: https://github.com/hyzor/hyzor-morphe-patches
* For Waze using Forsigh: https://github.com/Forsigh/waze-patches
* For CamScanner using Heval Morphe Patches: https://github.com/heval99/Heval-Morphe-Patches
* For Nova Launcher using hyzor: https://github.com/hyzor/hyzor-morphe-patches
* For AliExpress, Network Analyzer, Showly and TradingView using hxreborn: https://github.com/hxreborn/morphe-patches
* For Revanced: https://github.com/revanced/revanced-patches
* For Revanced Extended: https://github.com/inotia00/revanced-patches/tree/revanced-extended
* For Revanced Extended forked by lavinhoque33: https://github.com/lavinhoque33/revanced-patches
* For Revanced Extended Android 6 & 7: https://github.com/kitadai31/revanced-patches-android6-7/tree/revanced-extended

For Google Photos, use [gg-photos-loki](../src/patches/gg-photos-loki), [gg-photos-kasimeka](../src/patches/gg-photos-kasimeka) or [gg-photos-kazexor](../src/patches/gg-photos-kazexor). The Kasimeka and KazeXor recipes detect a compatible stock version from the selected patch bundle and retrieve the matching ARM64 bundle from APKMirror. KazeXor also offers a Beta choice that follows its pre-release patch channel; Kasimeka remains Stable-only while its upstream release source does not publish pre-releases. See the [Loki Google Photos guide](https://github.com/lokesh-sparrow/loki-patches/blob/main/docs/apps/google-photos.md).

For TradingView and Moovit, use [tradingview-hxreborn](../src/patches/tradingview-hxreborn) and [moovit-kveld9](../src/patches/moovit-kveld9), respectively.

For AliExpress, use [aliexpress-hxreborn](../src/patches/aliexpress-hxreborn).

For 17TRACK, Showly and Nova Launcher, use [17track-rimixyz](../src/patches/17track-rimixyz), [showly-hxreborn](../src/patches/showly-hxreborn) and [nova-launcher-hyzor](../src/patches/nova-launcher-hyzor), respectively.

For Trakt and Waze, use [trakt-hyzor](../src/patches/trakt-hyzor) and [waze-forsigh](../src/patches/waze-forsigh), respectively.

For CamScanner using Heval Morphe Patches, use [camscanner-heval99](../src/patches/camscanner-heval99). This target currently follows the upstream pre-release channel.

For Truecaller, Shazam and FX File Explorer using Heval Morphe Patches, use [truecaller-heval99](../src/patches/truecaller-heval99). Truecaller follows Heval's upstream default patch selection; this repository does not force optional Truecaller patches. Features exposed by Heval as in-app Patch settings can be configured there, while build-time-only patches require a custom selection before rebuilding. See the [patch list](https://github.com/heval99/Heval-Morphe-Patches#-patches-list) for available patches.

For WhatsApp, use [whatsapp-mightymich](../src/patches/whatsapp-mightymich). The default patch selection is provided by [MightyMich](https://github.com/mich111discord/MightyMichs-Patches).

For TickTick, use [ticktick-badfella](../src/patches/ticktick-badfella). See [patches](https://github.com/XBadFellaX/BadFella-Patches) for available patches.

For Adobe Acrobat, use [adobe-acrobat-rushiranpise](../src/patches/adobe-acrobat-rushiranpise). See [patches](https://github.com/rushiranpise/morphe-patches) for available patches.

For Network Analyzer, use [network-analyzer-hxreborn](../src/patches/network-analyzer-hxreborn). See [patches](https://github.com/hxreborn/morphe-patches) for available patches.

For Shazam, use [shazam-heval99](../src/patches/shazam-heval99). See [patches](https://github.com/heval99/Heval-Morphe-Patches) for available patches.

For FX File Explorer, use [fx-file-explorer-heval99](../src/patches/fx-file-explorer-heval99). See [patches](https://github.com/heval99/Heval-Morphe-Patches) for available patches.

For Flightradar24, use [flightradar24-rushiforai](../src/patches/flightradar24-rushiforai) or [flightradar24-jagjordi](../src/patches/flightradar24-jagjordi). See [rushiforai patches](https://github.com/rushiforai/morphe-patches) and [jagjordi patches](https://github.com/jagjordi/morphe-patches) for available patches. The universal `Bypass private DNS` patch is excluded by default in the jagjordi selection.

For Gmail, use [gmail-bearinmindcat](../src/patches/gmail-bearinmindcat) and see [bearinmindcat patches](https://github.com/bearinmindcat/morphe-patches).

For Smart Life, use [smart-life-amfakh](../src/patches/smart-life-amfakh). See [patches](https://github.com/amfakh/fakh-patches) for available patches.

For lavinhoque33 builds, use [youtube-lavinhoque33](../src/patches/youtube-lavinhoque33) and [youtube-music-lavinhoque33](../src/patches/youtube-music-lavinhoque33). Keep `GmsCore support` enabled for non-root installations.

---

### Q: I want to use a custom file options.json. How can I do it?

You should open the folder [Revanced-And-Revanced-Extended-Non-Root/src/options/](../src/options). It contains files revanced-extended.json, anddea.json... edit those file the same as you would options.json

For 17TRACK, use [rimixyz.json](../src/options/rimixyz.json). Nova Launcher and Trakt both use [hyzor.json](../src/options/hyzor.json).
For Google Photos using Kasimeka or KazeXor, use [kasimeka.json](../src/options/kasimeka.json) or [kazexor.json](../src/options/kazexor.json), respectively. Both start with the upstream default options.

For Waze, use [forsigh.json](../src/options/forsigh.json).

For AliExpress, Network Analyzer, Showly and TradingView, use [hxreborn.json](../src/options/hxreborn.json). For Moovit, use [kveld9.json](../src/options/kveld9.json).

For Truecaller, Shazam and FX File Explorer using Heval Morphe Patches, use [heval99.json](../src/options/heval99.json).

For WhatsApp, use [mightymich.json](../src/options/mightymich.json).

For TickTick, use [badfella.json](../src/options/badfella.json).

For Adobe Acrobat, use [rushiranpise.json](../src/options/rushiranpise.json).

For Flightradar24, use [rushiforai.json](../src/options/rushiforai.json) or [jagjordi.json](../src/options/jagjordi.json). For Gmail, use [bearinmindcat.json](../src/options/bearinmindcat.json).

For Smart Life, use [amfakh.json](../src/options/amfakh.json).

For lavinhoque33 builds, use [lavinhoque33.json](../src/options/lavinhoque33.json).

Revanced alias no longer use options.json anymore use directly `Revanced-And-Revanced-Extended-Non-Root/src/patches/` instead.

The options separate with patches name with `|`

Example Youtube apps include patches:

`Custom branding|-OappName="YouTube ReVanced" -OiconPath=ReVanced*Logo`

---

### Q: I am facing errors using your apps, what do I do?

I’m so sorry about this, but my repository only patches apps from “scripts” by other devs. I can’t fix errors when apps face errors, so if you get errors, please make an issue in [Revanced](https://github.com/revanced/revanced-patches), [Revanced Extended](https://github.com/inotia00/revanced-patches/tree/revanced-extended) or [Revanced Extended Android 6 & 7](https://github.com/kitadai31/revanced-patches-android6-7/tree/revanced-extended) repositories.

For issues with rimixyz or hyzor patches, use the [rimixyz issue tracker](https://github.com/rimixyz/morphe-patches/issues) or [hyzor issue tracker](https://github.com/hyzor/hyzor-morphe-patches/issues).

For issues with Forsigh Waze patches, use the [Forsigh issue tracker](https://github.com/Forsigh/waze-patches/issues).

For issues with Moovit patches, use the [kveld9 patch repository](https://codeberg.org/kveld9/kveld-extra-morphe-patches).

For issues with hxreborn patches, use the [hxreborn patch issue tracker](https://github.com/hxreborn/morphe-patches/issues).

For issues with Heval Morphe Patches, use the [heval99 patch issue tracker](https://github.com/heval99/Heval-Morphe-Patches/issues).

For issues with MightyMich patches, use the [MightyMich patch issue tracker](https://github.com/mich111discord/MightyMichs-Patches/issues).

For issues with badfella patches, use the [patch issue tracker](https://github.com/XBadFellaX/BadFella-Patches/issues).

For issues with rushiranpise patches, use the [patch issue tracker](https://github.com/rushiranpise/morphe-patches/issues).

For issues with jagjordi patches, use the [patch issue tracker](https://github.com/jagjordi/morphe-patches/issues).

For issues with amfakh patches, use the [patch issue tracker](https://github.com/amfakh/fakh-patches/issues).

For issues with lavinhoque33 patches, use the [lavinhoque33 patch issue tracker](https://github.com/lavinhoque33/revanced-patches/issues).

---

### Q: How do I know these apps are safe to use?

The build scripts are open-source and use GitHub Actions to patch the apps. Most stock APKs come from APKMirror; some recipes use other explicit sources, such as the app developer’s site. Review the sources and risks before installing modified APKs.

----
