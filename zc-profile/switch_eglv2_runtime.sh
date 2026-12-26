#!/usr/bin/env bash
# Switch Epic Games Launcher (eglv2) Fortnite DX12/Proton runtime safely with instant rollback.
# Usage: switch_eglv2_runtime.sh [ge-znver4 | proton-cachyos-zc | stock-ge | status]
set -euo pipefail

MODE="${1:-status}"
RT_DIR="/home/charl/.local/share/com.epicgames.eglv2/compat/runtime"
GE_DIR="${RT_DIR}/GE-Proton11-14"
GE_BAK="${RT_DIR}/GE-Proton11-14.stock-backup"
ZC_PROTON="/home/charl/.local/share/proton-cachyos-zc"
ZC_VKD3D="/home/charl/Projets/vkd3d-proton-zc/dist-znver4/bin"
FN_SYS32="/home/charl/.local/share/com.epicgames.eglv2/compat/compatdata/Fortnite/pfx/drive_c/windows/system32"

case "$MODE" in
  status)
    echo "Runtime dir:"
    ls -ld "$GE_DIR" "$GE_BAK" "$ZC_PROTON" 2>/dev/null || true
    echo "Fortnite prefix d3d12core.dll:"
    ls -lh "${FN_SYS32}/d3d12core.dll" "${FN_SYS32}/d3d12.dll" 2>/dev/null || true
    sha256sum "${FN_SYS32}/d3d12core.dll" "${ZC_VKD3D}/d3d12core.dll" 2>/dev/null || true
    ;;
  ge-znver4)
    # Restore real GE-Proton11-14 dir if symlinked
    if [ -L "$GE_DIR" ] && [ -d "$GE_BAK" ]; then
      rm -f "$GE_DIR"
      mv "$GE_BAK" "$GE_DIR"
    fi
    VKD_DIR="${GE_DIR}/files/lib/wine/vkd3d-proton/x86_64-windows"
    [ -f "${VKD_DIR}/d3d12core.dll.orig" ] || cp -a "${VKD_DIR}/d3d12core.dll" "${VKD_DIR}/d3d12core.dll.orig"
    [ -f "${VKD_DIR}/d3d12.dll.orig" ]     || cp -a "${VKD_DIR}/d3d12.dll"     "${VKD_DIR}/d3d12.dll.orig"
    chmod u+w "${VKD_DIR}/d3d12core.dll" "${VKD_DIR}/d3d12.dll"
    install -m 0755 "${ZC_VKD3D}/d3d12.dll"     "${VKD_DIR}/d3d12.dll"
    install -m 0755 "${ZC_VKD3D}/d3d12core.dll" "${VKD_DIR}/d3d12core.dll"
    if [ -d "$FN_SYS32" ]; then
      install -m 0755 "${ZC_VKD3D}/d3d12.dll"     "${FN_SYS32}/d3d12.dll"
      install -m 0755 "${ZC_VKD3D}/d3d12core.dll" "${FN_SYS32}/d3d12core.dll"
    fi
    echo "[OK] Active mode: ge-znver4 (GE-Proton11-14 EAC-safe Wine + custom znver4 TITAN RTX vkd3d-proton-zc)"
    ;;
  proton-cachyos-zc)
    if [ ! -d "$ZC_PROTON" ]; then
      echo "ERROR: $ZC_PROTON not found; run assemble_proton_zc.sh first" >&2
      exit 1
    fi
    if [ ! -L "$GE_DIR" ]; then
      mv "$GE_DIR" "$GE_BAK"
      ln -s "$ZC_PROTON" "$GE_DIR"
    fi
    if [ -d "$FN_SYS32" ]; then
      install -m 0755 "${ZC_VKD3D}/d3d12.dll"     "${FN_SYS32}/d3d12.dll"
      install -m 0755 "${ZC_VKD3D}/d3d12core.dll" "${FN_SYS32}/d3d12core.dll"
    fi
    echo "[OK] Active mode: proton-cachyos-zc (full Proton-CachyOS-ZC runtime symlinked into eglv2)"
    ;;
  stock-ge)
    if [ -L "$GE_DIR" ] && [ -d "$GE_BAK" ]; then
      rm -f "$GE_DIR"
      mv "$GE_BAK" "$GE_DIR"
    fi
    VKD_DIR="${GE_DIR}/files/lib/wine/vkd3d-proton/x86_64-windows"
    if [ -f "${VKD_DIR}/d3d12core.dll.orig" ]; then
      chmod u+w "${VKD_DIR}/d3d12core.dll" "${VKD_DIR}/d3d12.dll"
      cp -a "${VKD_DIR}/d3d12core.dll.orig" "${VKD_DIR}/d3d12core.dll"
      cp -a "${VKD_DIR}/d3d12.dll.orig"     "${VKD_DIR}/d3d12.dll"
      if [ -d "$FN_SYS32" ]; then
        install -m 0755 "${VKD_DIR}/d3d12.dll"     "${FN_SYS32}/d3d12.dll"
        install -m 0755 "${VKD_DIR}/d3d12core.dll" "${FN_SYS32}/d3d12core.dll"
      fi
    fi
    echo "[OK] Restored stock GE-Proton11-14"
    ;;
  *)
    echo "Usage: $0 [ge-znver4 | proton-cachyos-zc | stock-ge | status]" >&2
    exit 1
    ;;
esac
