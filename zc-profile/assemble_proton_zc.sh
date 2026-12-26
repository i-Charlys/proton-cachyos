#!/usr/bin/env bash
# Assemble local proton-cachyos-zc runtime from installed proton-cachyos-native
# + custom znver4/TITAN-RTX compiled vkd3d-proton (d3d12.dll, d3d12core.dll)
set -euo pipefail

SRC_PROTON="${1:-/usr/share/steam/compatibilitytools.d/proton-cachyos-native}"
VKD3D_DIST="${2:-/home/charl/Projets/vkd3d-proton-zc/dist-znver4/bin}"
DST_PROTON="${3:-/home/charl/.local/share/proton-cachyos-zc}"

if [ ! -d "$SRC_PROTON/files" ]; then
    echo "ERROR: base proton-cachyos-native not found at $SRC_PROTON" >&2
    exit 1
fi
if [ ! -f "$VKD3D_DIST/d3d12core.dll" ] || [ ! -f "$VKD3D_DIST/d3d12.dll" ]; then
    echo "ERROR: custom znver4 vkd3d-proton DLLs not found in $VKD3D_DIST" >&2
    exit 1
fi

rm -rf "$DST_PROTON"
mkdir -p "$DST_PROTON"

# Copy directory tree (use cp -a so we can safely replace DLLs & proton launcher without touching /usr)
cp -a "$SRC_PROTON"/. "$DST_PROTON"/
chmod -R u+w "$DST_PROTON"

# Drop in custom znver4 + TITAN RTX (0x1e02) vkd3d-proton DLLs
install -m 0755 "$VKD3D_DIST/d3d12.dll"     "$DST_PROTON/files/lib/wine/vkd3d-proton/x86_64-windows/d3d12.dll"
install -m 0755 "$VKD3D_DIST/d3d12core.dll" "$DST_PROTON/files/lib/wine/vkd3d-proton/x86_64-windows/d3d12core.dll"
echo "vkd3d-proton-zc (znver4 + TITAN RTX 0x1e02)" > "$DST_PROTON/files/lib/wine/vkd3d-proton/version"

# Tag version & compatibilitytool.vdf
echo "1766790000 proton-cachyos-zc-znver4-titanrtx" > "$DST_PROTON/version"
sed -i 's/proton-cachyos-native/proton-cachyos-zc/g' "$DST_PROTON/compatibilitytool.vdf" 2>/dev/null || true

# Patch proton launcher:
# 1) Guard protonfixes against STEAM_COMPAT_DATA_PATH without digits
# 2) Apply safe ZC TITAN RTX / 7900X3D defaults if unset by caller
python3 - "$DST_PROTON/proton" "$DST_PROTON/protonfixes/fix.py" <<'PYEOF'
import sys, pathlib

proton_p = pathlib.Path(sys.argv[1])
fix_p = pathlib.Path(sys.argv[2])

if fix_p.exists():
    txt = fix_p.read_text()
    old = "return re.findall(r'\\d+', os.environ['STEAM_COMPAT_DATA_PATH'])[-1]"
    new = "return (re.findall(r'\\d+', os.environ['STEAM_COMPAT_DATA_PATH']) or ['0'])[-1]"
    if old in txt:
        fix_p.write_text(txt.replace(old, new, 1))

ptxt = proton_p.read_text()
marker = "# ZC_SOVEREIGN_7900X3D_TITANRTX_DEFAULTS"
if marker not in ptxt:
    inject = """
# ZC_SOVEREIGN_7900X3D_TITANRTX_DEFAULTS
def _zc_apply_hw_defaults():
    import os
    defaults = {
        "PROTON_ENABLE_WAYLAND": "1",
        "PROTON_USE_NTSYNC": "1",
        "WINENTSYNC": "1",
        "VKD3D_DISABLE_EXTENSIONS": "VK_NV_raw_access_chains",
        "VKD3D_SWAPCHAIN_LATENCY_FRAMES": "1",
        "VKD3D_SWAPCHAIN_IMAGES": "3",
        "VKD3D_SWAPCHAIN_PRESENT_MODE": "IMMEDIATE",
    }
    for k, v in defaults.items():
        os.environ.setdefault(k, v)
_zc_apply_hw_defaults()
"""
    anchor = "import os\n"
    if anchor in ptxt:
        ptxt = ptxt.replace(anchor, anchor + inject, 1)
        proton_p.write_text(ptxt)
PYEOF

echo "[OK] Assembled custom runtime at: $DST_PROTON"
ls -lh "$DST_PROTON/files/lib/wine/vkd3d-proton/x86_64-windows/"
