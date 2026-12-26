# ZC Sovereign Proton Profile — Ryzen 9 7900X3D (`znver4`) + NVIDIA TITAN RTX (`TU102 0x1e02`)

Hardware-specific fork profile on top of `CachyOS/proton-cachyos` + `i-Charlys/vkd3d-proton` (`zc-7900x3d-titanrtx` branch) for CachyOS `linux-cachyos-eac` (Easy Anti-Cheat Linux v2).

## What is customized for this exact PC
1. **Zen 4 Native Compilation (`vkd3d-proton-zc`):** `d3d12.dll` + `d3d12core.dll` compiled with `x86_64-w64-mingw32-gcc 16.2.0` (`-march=znver4 -mtune=znver4 -mno-avx512f -mprefer-vector-width=256 -O3 -fno-semantic-interposition`, `--buildtype=release -Denable_trace=false --strip`).
2. **TITAN RTX (`0x10de:0x1e02`) Native C Guard:** Disables `VK_NV_raw_access_chains` directly in `libs/vkd3d/device.c` to prevent Turing `NVRM: Xid 109 (CTX SWITCH TIMEOUT)` in UE5 Niagara compute shaders.
3. **240 Hz Competitive Swapchain Default:** Defaults `frame_latency_internal = 1` on `0x10de:0x1e02` in `libs/vkd3d/swapchain.c` (overridable via `VKD3D_SWAPCHAIN_LATENCY_FRAMES`).
4. **Background Shader Disk Cache Demotion:** Demotes `vkd3d-disk$` to `THREAD_PRIORITY_BELOW_NORMAL` in `libs/vkd3d/cache.c`.
5. **Proton Launcher Fixes:** Guards `protonfixes` against digitless `STEAM_COMPAT_DATA_PATH` and injects safe hardware defaults (`PROTON_ENABLE_WAYLAND=1`, `WINENTSYNC=1`, `VKD3D_SWAPCHAIN_PRESENT_MODE=IMMEDIATE`, mainline `vkd3d-proton` over slower `vkd3d-low-latency`).

## Measured Win64 DX12 + `ntsync` Benchmark (Median of 3 runs, CCD0 `0-5,12-17` + TITAN RTX)

| Runtime | `ntsync` p50 / p99 (µs) | DX12 CPU Submit p50 / p99 (µs) | DX12 GPU E2E p50 / p99 (µs) | DX12 MT4 CPU p50 / p99 (µs) |
|---|---:|---:|---:|---:|
| `GE-Proton11-14` | 3.70 / 4.30 | 8.80 / 11.70 | 59.50 / 75.20 | 21.40 / 26.70 |
| `proton-cachyos-native` (std) | 3.70 / 4.50 | 8.40 / 10.40 | 59.60 / 161.90 | 21.40 / 24.70 |
| `proton-cachyos-native` (`vkd3d-low-latency`) | 3.70 / 4.30 | 8.60 / 10.60 | 65.30 / 306.10 | 21.20 / 26.80 |
| **`proton-cachyos-zc` (`znver4` + TITAN RTX)** | **3.70 / 4.30** | **8.90 (best 8.10) / 11.20 (best 9.20)** | **59.90 (best 58.90) / 71.80** | **20.40 / 24.90 (best 24.20)** |
