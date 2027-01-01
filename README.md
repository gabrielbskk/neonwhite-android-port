<p align="center">
  <img src="icon.png" alt="Neon White" width="160" height="160">
</p>

<h1 align="center">Neon White Android Port</h1>

<p align="center">
  <strong>Experimental Android port of <em>Neon White</em> (title ID <code>0100B9201406A000</code>, SDK 13)</strong><br>
  Built with <a href="https://github.com/shirai91/nx2android">nx2android</a> — Nintendo Switch games running natively on Android
</p>

<p align="center">
  <img alt="Status" src="https://img.shields.io/badge/status-boots%20%26%20renders-brightgreen">
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android%2010%2B-blue">
  <img alt="GPU" src="https://img.shields.io/badge/GPU-Adreno%20(recommended)%20%7C%20Mali%2FPowerVR%20experimental-orange">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-lightgrey">
  <img alt="Repo" src="https://img.shields.io/badge/repo-public-brightgreen">
</p>

---

## 🎮 Status

| Component | Status | Notes |
|-----------|--------|-------|
| **Boot** | ✅ | Reaches title screen |
| **Rendering** | ✅ | ~46 fps baseline; **~60 fps sustained with optimizations** on Adreno 740 (SM-S911B) |
| **Audio** | ✅ | Intro movie plays with sound |
| **Input** | ✅ | Touch / gamepad works |
| **Saves** | ⚠️ | Save files created; **persistence across restarts not verified** |
| **Shaders** | ✅ | 55,686 shaders translated |
| **Memory** | ✅ | 1 GB app_pool fix applied |

**Tested on:** Samsung Galaxy S23 (SM-S911B) — Snapdragon 8 Gen 2 / **Adreno 740** / Android 16 (API 36) / One UI 6

> Only Adreno 740 was tested. Other Adreno (730/660/650), Mali, Xclipse, PowerVR are untested.

---

## 📁 Repository Structure

```
neonwhite-android-port/
├── icon.png                          # App icon
├── README.md                         # This file
├── .gitignore                        # Ignores APK, data pack, keys, build artifacts
├── 0100B9201406A000/                 # Game profile (nx2android metadata)
│   ├── android.tsv                   # Android-specific settings (optimized env vars)
│   ├── game.tsv                      # Core game metadata (handheld)
│   ├── shader_map.tsv                # Shader translation map
│   ├── shader_facts.tsv              # Shader facts
│   ├── shader_pairs.tsv              # Shader pairs
│   ├── bf_want.tsv                   # Buffer wants
│   ├── pso_manifest.tsv              # Pipeline manifest
│   └── shader_map.tsv.conflicts.tsv  # Map conflicts
├── docs/
│   ├── BUILD.md                      # Build instructions
│   └── STATUS.md                     # Detailed status, optimization results & checklist
└── scripts/
    ├── install.sh                    # Install APK + data pack
    └── monitor.sh                    # Capture logs on device
```

> **Nothing from the game is hosted here.** No APK, no NSP/XCI, no `prod.keys`, no extracted RomFS/shaders, no data pack. Only the nx2android profile metadata (TSVs).

---

## 📋 Requirements

| | Minimum (estimated) | Tested / Recommended |
|---|---|---|
| **Android** | 10 (API 29) | 14+ (One UI 6 / HyperOS / Pixel UI) |
| **GPU** | Vulkan 1.1+ | **Adreno 740** (system driver) |
| **Storage** | ~5.5 GB free | 8 GB+ (data pack 4.9 GB + cache) |
| **RAM** | **6 GB** ⚠️ | **8 GB+** (S23 = 8 GB) |
| **Access** | ADB | Root (Termux) or ADB |

> ⚠️ **RAM/Storage are estimated** — only tested on **one device** (Galaxy S23, 8 GB RAM).  
> 4 GB devices **will OOM**; 6 GB *might* work but untested. GPU requirements based on Vulkan 1.1+ availability.

### Prerequisites
- Your own legally dumped **Neon White NSP/XCI** + `prod.keys`
- Android 10+ (API 29+) with Vulkan 1.1+
- ~5 GB free on device for the data pack
- Root **or** ADB access for install

### Build
Follow [`docs/BUILD.md`](docs/BUILD.md) — builds APK + data pack from your dump.

### Install
```bash
# On device (Termux with root) or via ADB
./scripts/install.sh NeonWhite-launcher.apk NeonWhite-data
```

### Play
1. Open **Neon White Launcher** app
2. Tap **IMPORT GAME DATA (.zip)** → select `NeonWhite-game.zip`
3. (Optional) **IMPORT DRIVER (.so)** → select Turnip driver ZIP
4. Tap **PLAY**

---

## 🎯 GPU Compatibility

| GPU | Recommended Driver | Status |
|-----|-------------------|--------|
| **Adreno 740** | System (default) / Turnip | ✅ Tested — ~60 fps sustained with profile optimizations |
| **Adreno 730/660/650** | System / Turnip | ⚠️ Untested |
| **Mali (PanVK)** | PanVK / kbase | ⚠️ Experimental — BC decode on CPU, geometry shaders untested |
| **Xclipse (RADV)** | RADV-Xclipse | ⚠️ Experimental — untested |
| **PowerVR** | System only | ⚠️ Experimental — vertex buffer rebind quirk, BC decode on CPU |

> **Default = System driver.** Import a Turnip ZIP only if you want to test Mesa's Vulkan driver.
> Mali and PowerVR lack BC hardware support; textures decode on CPU (4–8× memory). The nx2android README lists them as unsupported; the code has a fallback so they *may* run but are untested here.

---

## ⚡ Optimizations Applied

The profile in `0100B9201406A000/` includes the following tested optimizations (Adreno 740):

| Setting | Value | Effect |
|---------|-------|--------|
| `op_mode` | `handheld` | Renders at 720p (2.25× fewer pixels than 1080p docked) |
| `DM_VK_MT_REPLAY` | `1` | Multithreaded Vulkan replay (replay thread) |
| `DM_VK_PACE_MEASURE` | `1` | Aligns pacing to actual panel vsync |
| `DM_GPU_TURBO` | `need` | Boosts GPU clock only when frame misses target |

**Result:** gameplay ~60 fps sustained (frame time p50 16.7 ms, p95 ~20 ms, 0 drops at each 300-frame checkpoint), SoC ~52°C vs 64°C baseline.

> The 60 fps result was measured with additional `DM_OPMODE=0` and `DM_OPMODE_LOCK=1` in `env.txt` at runtime. These were removed from the persisted profile to keep only compiling keys.

See [`docs/STATUS.md`](docs/STATUS.md#optimization-results-adreno-740-sm-s911b) for full A/B table and caveats.

---

## 📚 Documentation

- [`docs/BUILD.md`](docs/BUILD.md) — Step-by-step build from dump to APK + data pack
- [`docs/STATUS.md`](docs/STATUS.md) — Current status, memory-profile fix, optimization results, test checklist

---

## ⚖️ Legal

This repository contains **only metadata** (TSV profiles, build scripts, docs) generated by nx2android tooling.  
**No game assets, code, keys, or binaries are distributed here.** You must own a legal copy of Neon White and dump it yourself.

---

## 🤝 Credits

- [nx2android](https://github.com/shirai91/nx2android) — The porting framework
- [Ryujinx](https://github.com/Ryujinx/Ryujinx) — Shader translation / NVN implementation
- [Mesa / Turnip](https://gitlab.freedesktop.org/mesa/mesa) — Open-source Adreno Vulkan driver
- Nintendo / Angel Matrix — Neon White

---

<p align="center">
  <em>Made with 💜 for the homebrew community</em>
</p>
