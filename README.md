# Neon White Android Port

Port of **Neon White** (Title ID: `0100B9201406A000`) to Android using [nx2android](https://github.com/shirai91/nx2android).

## Status
- **Experimental** - provisional profile, values guessed from survey
- **Unity game** - shaders are Shader objects in UnityFS bundles
- **SDK 13** - not Mario's 16, NVN object sizes differ

## Requirements
- **Original game dump**: NSP/XCI + `prod.keys` from your own Switch
- **Android 10+** (API 29+)
- **Vulkan 1.1+** GPU
- **Storage**: ~5 GB for data pack + 4 GB for game files

## GPU Compatibility

| GPU | Driver | Notes |
|-----|--------|-------|
| **Adreno** | Turnip (Mesa) | Recommended - best compatibility |
| **Mali** | PanVK (kbase) | Experimental - requires Mali v6+ |
| **Xclipse** | RADV-Xclipse | Works on Exynos 2200/2400 |
| **PowerVR** | System driver only | No custom driver available |

## Building from Source

### Prerequisites
```bash
# Install nx2android dependencies
pip install lz4 pillow pycryptodome fonttools capstone zstd
# Android NDK r27c
# .NET SDK 10
```

### Build
```bash
# Clone nx2android
git clone https://github.com/shirai91/nx2android
cd nx2android

# Configure
python3 -m porter config keys /path/to/prod.keys
python3 -m porter config ndk /path/to/android-ndk-r27c

# Build (experimental profile)
python3 -m porter port --experimental "/path/to/Neon White.nsp" --out ./out
```

## Repository Contents
This repo contains **only** the port profile (`0100B9201406A000/`) and documentation.
No APK, no extracted game data, and no shader caches are hosted here.

Build the APK and data pack locally from your own legal NSP dump; the generated
`NeonWhite-data/` and APK stay on your machine and are git-ignored.

## Game Profile
Provisional profile in `0100B9201406A000/`:
- `game.tsv` - module loading, memory layout
- `android.tsv` - Android-specific settings
- `shader_*.tsv` - shader translation mapping

## Known Issues
- **Provisional profile**: values guessed from survey, may not start
- **No heap check**: boots in Mac host, keeps guessed heap keys
- **SDK 13**: not Mario's SDK 16, NVN object sizes differ
- **Unity shaders**: Shader objects in UnityFS bundles

## Credits
- [nx2android](https://github.com/shirai91/nx2android) - core porting framework
- [nxnative](https://github.com/seedds/nxnative) - Switch host for Android
- Ryujinx shader translator

## Legal
This port requires your own legally dumped game files and `prod.keys`. No game assets or keys are included.
