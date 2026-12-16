# LineageOS 24.0 for the Redmi Note 11 (spes/spesn): calcifer-av

Local manifest and scripts for calcifer-av's unofficial LineageOS 24.0 (Android 17) build for the Redmi Note 11
(`spes`/`spesn`, Snapdragon 680), with root built into the kernel and Google apps (MindTheGapps).

Releases and the updater feed: [calcifer-av/lineage_ota_spes](https://github.com/calcifer-av/lineage_ota_spes).
calcifer-av's AxionOS 16 build for the same phone: [calcifer-av/axion_manifest_spes](https://github.com/calcifer-av/axion_manifest_spes).

## What it is built from

The device port is Shaddowalker-26's (`lineage-24.0` branches of the device tree, vendor tree, `hardware/xiaomi` and
XiaomiParts). Two projects come from calcifer-av:

| Project | Repository and branch | Changes |
|---|---|---|
| `device/xiaomi/spes` | [calcifer-av/android_device_xiaomi_spes](https://github.com/calcifer-av/android_device_xiaomi_spes) `lineage-24.0-calcifer` | MindTheGapps when `WITH_GMS=true`; updater feed in `lineage_ota_spes` |
| `kernel/xiaomi/spes` | [calcifer-av/axion_kernel_xiaomi_spes](https://github.com/calcifer-av/axion_kernel_xiaomi_spes) `axion-16` | Linux 4.19 with CIP security fixes, SukiSU Nova (builtin), SUSFS v2.4.0 and NoMount. The same kernel as the AxionOS 16 build |

`patches/` holds one source patch, applied by `build.sh`: `libmeminfo` skips the GPU memory map that the 4.19 kernel
does not have (from Shaddowalker-26's lineage24-patches-spes). His other patches are left out: one disables ART's
method access checks, and the feature patches include ignoring apps' screenshot protection.

## Build

On the build VM (the Oracle instance `oneui`, tree in `~/lineage24`):

```sh
mkdir -p ~/lineage24 && cd ~/lineage24
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --depth=1
git clone -b lineage-24.0 https://github.com/calcifer-av/lineage_manifest_spes.git .repo/local_manifests
repo sync -c -j"$(nproc --all)" --force-sync --no-clone-bundle --no-tags
.repo/local_manifests/scripts/gen-keys.sh                  # once, then back the keys up
nohup setsid .repo/local_manifests/scripts/build.sh >/dev/null 2>&1 < /dev/null &
```

`build.sh` applies `patches/`, runs `lunch lineage_spes-cp2a-userdebug` and `m bacon` with `WITH_GMS=true` in
`out-gapps` behind an `out` link (`WITH_GMS=false` builds the vanilla flavour in `out-vanilla`). Status is in
`~/lineage-notes/spes/STATUS-build`, the log in `build.log` next to it. `scripts/verify-build.sh` checks the result.

## Scripts

| Script | What it does |
|---|---|
| `build.sh` | Applies the patches, then builds detached with status files; archives the previous log |
| `apply-patches.sh` | Applies `patches/series`; safe to run again |
| `verify-build.sh` | Checks the zip, signatures, kernel root features and fastboot images |
| `gen-keys.sh` | Creates this project's signing keys once (separate from the AxionOS build's keys) |
| `backup-keys.sh` | Encrypts the keys into one file to store off the VM; run it interactively over `ssh -t` |
| `make-ota-json.sh` | Prints the updater index for a release zip (LineageOS 24.0 format) |

## Releasing

1. `scripts/verify-build.sh` must print `RESULT: ALL_OK`.
2. Save the pinned manifest: `repo manifest -r -o manifest.xml`.
3. Create a release on `lineage_ota_spes` tagged `lineage-24.0-<date>`, with the zip, `boot.img`, `dtbo.img`,
   `vendor_boot.img`, `vbmeta.img`, `SHA256SUMS` and `manifest.xml`. GitHub release assets must stay under 2 GiB.
4. Check that the zip downloads from the release link, then generate `spes/gapps.json` with `make-ota-json.sh`, add
   the notes to `changelog.md`, and push.
5. Tag the kernel commit with the release tag.

## Monthly update

1. `repo sync` for the LineageOS security patch.
2. Merge Shaddowalker-26's new `lineage-24.0` commits into `lineage-24.0-calcifer` (merge, never rebase).
3. The kernel is shared with the AxionOS build: update it there (see axion_manifest_spes) and both builds pick it up.
4. Build, verify, release.

## Credits

[LineageOS](https://lineageos.org); [Shaddowalker-26](https://github.com/Shaddowalker-26) for the spes port and kernel;
the [CIP project](https://www.cip-project.org/); [MindTheGapps](https://gitlab.com/MindTheGapps);
[SukiSU Nova](https://github.com/SukiSU-Nova/SukiSU-Nova); simonpunk ([SUSFS](https://gitlab.com/simonpunk/susfs4ksu))
and [JackA1ltman](https://github.com/JackA1ltman/NonGKI_Kernel_Build_2nd) for the 4.19 port;
[maxsteeel](https://github.com/maxsteeel/nomount) for NoMount.
