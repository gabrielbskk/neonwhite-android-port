# Status and known issues

## Current state

**Boots and renders on device.** Tested on a rooted Samsung Galaxy S23
(SM-S911B, Snapdragon 8 Gen 2 / Adreno 740, Android 16) with the system Adreno
Vulkan driver (512.676.1); Turnip was not needed.

- Unity initialises and the game renders.
- Intro movie decodes and plays, then the title screen appears (`NEW GAME` /
  `OPTIONS`) with the on-screen gamepad overlay.
- **Gameplay itself is playable**: confirmed entering a real level and
  playing with the on-screen gamepad overlay (~46 fps baseline, SoC ~64 °C on the
  SM-S911B).
- With optimizations (handheld + MT replay + GPU turbo + pace measure):
  gameplay ~60 fps sustained (frame time p50 ~16.7 ms, p95 ~20 ms, 0 dropped frames over 4500 frames).
- No crash during sessions; `saves/`, `vk_pipelines.bin` and
  `vk_pipeline_cache.bin` are created in the app's files folder.
- The host library must not have a `DT_NEEDED` entry for `libvulkan.so.1`
  (that was the cause of the earlier silent launch death). Check with
  `readelf -d libdmhost.so | grep NEEDED`. The current Android host loads the
  system Vulkan driver through `dlopen("libvulkan.so")` instead.

**Not yet verified:** save persistence across restarts, long sessions / thermal
sustained performance beyond 80s, and other GPUs/drivers.

**Profile note:** `fps_target`, `fps_hold`, `present_interval` were removed from
`game.tsv` — they do not compile with current nx2android (commit 5d00896).
The 60 fps result came from `env.txt` with `DM_OPMODE=0`, `DM_OPMODE_LOCK=1`,
`DM_VK_MT_REPLAY=1`, `DM_VK_PACE_MEASURE=1`, `DM_GPU_TURBO=need` + `op_mode handheld`.
Current profile keeps only the three that compile: `DM_VK_MT_REPLAY=1`,
`DM_VK_PACE_MEASURE=1`, `DM_GPU_TURBO=need` + `op_mode handheld` in `game.tsv`.

## Optimization results (Adreno 740, SM-S911B)

| Test | Config | Frame p50 | Frame p95 | Dropped | GPU p50 | Temp | Verdict |
|------|--------|-----------|-----------|---------|---------|------|---------|
| Baseline | docked, defaults | 16.7 ms | ~38 ms | 7/300 | 2–4 ms | ~64°C | 46 fps gameplay |
| 1 | `DM_OPMODE=0` (handheld) | 16.7 ms | ~20 ms | 0/300 | 11–15 ms | ~53°C | **PASS** |
| 2 | + `DM_VK_MT_REPLAY=1` | 16.5 ms | ~19 ms | 0/300 | 11 ms | ~53°C | **PASS** |
| 3 | + `DM_NVN_ASYNC=1` | N/A | N/A | N/A | N/A | N/A | App backgrounded, untestable |
| 4 | + `DM_VK_PACE_MEASURE=1` | 16.7 ms | ~20 ms | 0/300 | 11–13 ms | ~50°C | **PASS** |
| 5 | + `DM_GPU_TURBO=need` | 16.7 ms | ~18 ms | 0/300 | 7–12 ms | ~52°C | **PASS** |

**Notes on table:**
- Tests 1–5 are cumulative (each adds to previous), so individual gains are not isolated.
- GPU p50 in docked (2–4 ms) vs handheld (11–15 ms) is incoherent; needs re-measurement.
- "Sustained" covers only ~80 s; 30 min thermal session needed.
- 0 drops over 4500 frames: log shows 0/300 at each 300-frame checkpoint; full log not published.

## Current profile config (compiles)

`0100B9201406A000/android.tsv`:
```
env	DM_VK_MT_REPLAY=1
env	DM_VK_PACE_MEASURE=1
env	DM_GPU_TURBO=need
```

`0100B9201406A000/game.tsv`:
```
op_mode	handheld
```

## Memory profile

Neon White is Unity with virtual address memory and **no heap** set. The
profile uses:

| Key | Value | Why |
|-----|-------|-----|
| `mem_reserve` | `0x1b0000000` | 6.75 GB guest block |
| `mem_alias` | `0x118000000` | 4.375 GB alias region |
| `mem_stack` | `0x80000000` | 2 GB stack region (Unity thread bursts) |
| `app_pool` | `0x40000000` | 1 GB application pool |

With the default 3.21 GB pool (`0xCD500000`), Unity's `StandardAllocator`
takes almost the whole pool (~3.14 GB) as one address region at startup; the
game then reserves its own regions above it and exhausts the 4.375 GB alias
region at ~1.7 s (`AllocateAddressRegion` refused with `0x1803`), crashing with
`SIGSEGV` in guest code. Lowering `app_pool` to 1 GB leaves room in the alias
region: the allocator takes ~0.94 GB and the game's own regions reach about
+3.3 GB of 4.38 GB during movie/menu loading, with no refusals.

## Profile details

- SDK **13** (not the SDK 16 some known-working profiles use), so NVN object
  sizes differ from those profiles.
- No heap check was needed after switching to the 1 GB pool.
- Unity shaders are `Shader` objects inside UnityFS bundles; shader mapping
  TSVs are still provisional.
- Data pack `profile_h` in `nx2a-data.json` must match the profile the host
  was built with. Rebuild both after editing any `.tsv`.

## Debugging checklist

The app writes its own log to the app's files folder before anything else
starts, so always check it first:

```bash
# via root / adb
cat /sdcard/Android/data/org.nx2a.t0100b9201406a000/files/log.txt
cat /sdcard/Android/data/org.nx2a.t0100b9201406a000/files/log.prev.txt
```

Look for `AllocateAddressRegion ... refused` / `result 0x1803` (memory
profile), `CRASH sig=11` (guest crash with `pc=main+offset`), or a `[RED]`
line. `[dm] guest AS ... alias ... stack ...` shows the active layout.

Other things to check:

1. **Data pack location** - the app reads `RomFS/`, `env.txt`,
   `shaders.dmsv` from
   `/sdcard/Android/data/org.nx2a.t0100b9201406a000/files/`; a copy in another
   folder is only used with `DM_ROMFS=...` plus **All files access**.
2. **Vulkan driver** - the system Adreno driver works; if switching drivers
   pack one with `--extra-so` / `apkdriver.py`.
3. **Crash buffers** - `logcat -b crash -d`, `/data/tombstones/`,
   `dmesg | tail`, and `logcat -d | grep -iE "nx2a|dmhost|DEBUG|SIG"`.
4. **Heap / memory layout** - if the log stops in guest code, check the
   `mem_*` / `app_pool` values in `game.tsv` first.
5. **Shader translation** - if it reaches graphics init, capture shaders on
   device (`DM_VK_CAPTURE` or the profile's shader capture path).

## Legal

This repository contains no game assets, no keys, and no APK. The profile TSVs
only carry title metadata and shader translation mappings generated by
nx2android tooling.
