<h1 align="center">
  <br>
      Frequently Asked Questions
  <br>
</h1>

### Q: I'm facing a playback issue (Video stop loading after start 10-30s). How can I fix it?

The issue might be that your Android OS is preventing MicroG (GMS Core) from running in the background. Follow these instructions to resolve the problem.

[https://dontkillmyapp.com/](https://dontkillmyapp.com/)

---

### Q: How do I use this repository for patching my own app?

You should [fork](https://github.com/FiorenMas/Revanced-And-Revanced-Extended-Non-Root/fork) the repository, and then go to the `Action` tab
![Click Action](../docs/image/FAQ/patching-app-1.png)

Click "I understand my workflows, go ahead and enable them"
![Click "I understand my workflows, go ahead and enable them"](../docs/image/FAQ/patching-app-2.png)

Follow these steps to run the workflow for Manual Patch apps!
![](../docs/image/FAQ/patching-app-3.png)

For YouTube and YouTube Music using lavinhoque33's ReVanced Extended patches, select `RVX-lavinhoque33` in the `1. Manual Patch` workflow.

For AliExpress using hxreborn's Morphe patches, select `hxreborn` in the `1. Manual Patch` workflow.

For Truecaller using Heval Morphe Patches, select `heval99` in the `1. Manual Patch` workflow.

For Flightradar24 using jagjordi patches, select `jagjordi` in the `1. Manual Patch` workflow.

For WhatsApp using MightyMich patches, select `MightyMich` in the `1. Manual Patch` workflow.

And then go to Readme click download your patched apps!

---

### Q: I want to use custom patches for patching my apps. How can I do it?

You should open the folder `Revanced-And-Revanced-Extended-Non-Root/src/patches/`. It contains a lot of folders that are named after the apps you’re patching. Each folder has two files: exclude-patches and include-patches. Edit these files with the patches you like, putting one patch per line, following the patches list here:

* For AliExpress using hxreborn: https://github.com/hxreborn/morphe-patches
* For Revanced: https://github.com/revanced/revanced-patches
* For Revanced Extended: https://github.com/inotia00/revanced-patches/tree/revanced-extended
* For Revanced Extended forked by lavinhoque33: https://github.com/lavinhoque33/revanced-patches
* For Revanced Extended Android 6 & 7: https://github.com/kitadai31/revanced-patches-android6-7/tree/revanced-extended

For AliExpress, use [aliexpress-hxreborn](../src/patches/aliexpress-hxreborn).

For Truecaller using Heval Morphe Patches, use [truecaller-heval99](../src/patches/truecaller-heval99). See the [patch list](https://github.com/heval99/Heval-Morphe-Patches#-patches-list) for available patches.

For Flightradar24, use [flightradar24-jagjordi](../src/patches/flightradar24-jagjordi). See [jagjordi patches](https://github.com/jagjordi/morphe-patches) for available patches. The universal `Bypass private DNS` patch is excluded by default.

For WhatsApp, use [whatsapp-mightymich](../src/patches/whatsapp-mightymich). The default patch selection is provided by [MightyMich](https://github.com/mich111discord/MightyMichs-Patches).

For lavinhoque33 builds, use [youtube-lavinhoque33](../src/patches/youtube-lavinhoque33) and [youtube-music-lavinhoque33](../src/patches/youtube-music-lavinhoque33). Keep `GmsCore support` enabled for non-root installations.

---

### Q: I want to use a custom file options.json. How can I do it?

You should open the folder [Revanced-And-Revanced-Extended-Non-Root/src/options/](../src/options). It contains files revanced-extended.json, anddea.json... edit those file the same as you would options.json

For AliExpress, use [hxreborn.json](../src/options/hxreborn.json).

For Truecaller using Heval Morphe Patches, use [heval99.json](../src/options/heval99.json).

For Flightradar24, use [jagjordi.json](../src/options/jagjordi.json).

For WhatsApp, use [mightymich.json](../src/options/mightymich.json).

For lavinhoque33 builds, use [lavinhoque33.json](../src/options/lavinhoque33.json).

Revanced alias no longer use options.json anymore use directly `Revanced-And-Revanced-Extended-Non-Root/src/patches/` instead.

The options separate with patches name with `|`

Example Youtube apps include patches:

`Custom branding|-OappName="YouTube ReVanced" -OiconPath=ReVanced*Logo`

---

### Q: I am facing errors using your apps, what do I do?

I’m so sorry about this, but my repository only patches apps from “scripts” by other devs. I can’t fix errors when apps face errors, so if you get errors, please make an issue in [Revanced](https://github.com/revanced/revanced-patches), [Revanced Extended](https://github.com/inotia00/revanced-patches/tree/revanced-extended) or [Revanced Extended Android 6 & 7](https://github.com/kitadai31/revanced-patches-android6-7/tree/revanced-extended) repositories.

For issues with hxreborn patches, use the [hxreborn patch issue tracker](https://github.com/hxreborn/morphe-patches/issues).

For issues with Heval Morphe Patches, use the [heval99 patch issue tracker](https://github.com/heval99/Heval-Morphe-Patches/issues).

For issues with jagjordi patches, use the [jagjordi patch issue tracker](https://github.com/jagjordi/morphe-patches/issues).

For issues with MightyMich patches, use the [MightyMich patch issue tracker](https://github.com/mich111discord/MightyMichs-Patches/issues).

For issues with lavinhoque33 patches, use the [lavinhoque33 patch issue tracker](https://github.com/lavinhoque33/revanced-patches/issues).

---

### Q: How do I know these apps are safe to use?

You can rest assured that it’s safe because my code is 100% open-source and uses GitHub Actions to patch the apps. The apk files used for patching are downloaded from the trusted site “APKMirror”.

----
