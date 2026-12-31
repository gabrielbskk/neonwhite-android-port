# Building the port

This repository only holds the game **profile** (`0100B9201406A000/`) and docs.
The APK and data pack are built locally from your own legally dumped game.

## Requirements

- Your own **Neon White** dump (title ID `0100B9201406A000`, base game `v0`),
  NSP or XCI, plus a `prod.keys` file from your own console
- [nx2android](https://github.com/shirai91/nx2android) source tree
- Python 3.10+
- Android NDK **r27c**
- .NET SDK **10**
- ~15 GB free disk space for the build
- For installing on the device: Android 10+ (API 29+), a Vulkan 1.1+ GPU
  (Adreno with Turnip recommended; see the GPU table in the README) and `adb`

On-device building (Termux) works but needs an Ubuntu proot with
`qemu-user-x86_64` because Google's Android build tools and the JDK are x86_64.

## 1. Get nx2android

```bash
git clone https://github.com/shirai91/nx2android
cd nx2android
pip install lz4 pillow pycryptodome fonttools capstone zstd
```

## 2. Drop the profile in

The profile in this repo is a **provisional/experimental** profile guessed from a
dump survey (there is no upstream profile for Neon White yet). Copy it into the
nx2android games tree:

```bash
mkdir -p nxnative/dm/games/0100B9201406A000
cp /path/to/neonwhite-port/0100B9201406A000/*.tsv nxnative/dm/games/0100B9201406A000/
```

## 3. Configure toolchains

```bash
python3 -m porter config keys /path/to/prod.keys
python3 -m porter config ndk /path/to/android-ndk-r27c
# optional: python3 -m porter tools --download
```

## 4. Build

```bash
python3 -m porter port --experimental "/path/to/Neon White.nsp" --out ./out
```

Outputs:

- `out/NeonWhite.apk`
- `out/NeonWhite-data/` (RomFS + `shaders.dmsv` + `env.txt` + `mods/`)

## 5. Install

Easiest is to let nx2android install over adb:

```bash
python3 -m porter install ./out/NeonWhite-data --apk ./out/NeonWhite.apk
```

Or manually:

```bash
adb install -r out/NeonWhite.apk
adb push out/NeonWhite-data/. /sdcard/Android/data/org.nx2a.t0100b9201406a000/files/
```

If you keep the data pack elsewhere on the SD card (for example
`/sdcard/NeonWhite-data`), the app needs **All files access** to read it and
`DM_ROMFS=/sdcard/NeonWhite-data/RomFS` in the app's `env.txt` (what
`porter install --romfs-at` does).

## Notes

- Package name: `org.nx2a.t0100b9201406a000`
- Activity: `android.app.NativeActivity`
- `profile_h` in the data pack must match the profile the APK was built with;
  rebuild both after editing any `.tsv`.
- Do not link the host against the NDK `libvulkan.so` stub: it makes
  `libdmhost.so` depend on `libvulkan.so.1`, which cannot be resolved in the
  app sandbox and kills the process before it logs anything. Verify with
  `readelf -d libdmhost.so | grep NEEDED`.
- After changing a profile, a host-only rebuild can be swapped into an
  existing APK (same signer, keeps assets) with `apkdriver.py <old.apk>
  <new.apk> <signing-key.json> --host <libdmhost.so>`, and the active data
  pack's `nx2a-data.json` `profile_h` updated to the new header hash.
