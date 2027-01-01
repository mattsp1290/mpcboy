#!/usr/bin/env bash
# Install mpcboy into the MPC desktop software on this Mac (MPC 3.10.2 or later; MPC 3.11's release
# notes list Plugin SDK plugins on macOS). Development install, like scripts/install_mac_vst.sh for Live.
#
# Starts from the MPC package folder that scripts/check.sh (package_mpc.py) writes to dist/, and the
# Mac VST2 bundle (preset mac-vst). In a staging copy of the folder it adds one thin .vst per Mac CPU
# (the SDK validator and the MPC software take no universal binaries), the matching plugin.json keys
# and the Mac editor's art, checks the folder with the SDK validator, then installs it with the
# SDK's mpc_local.py into <Documents>/MPC 3/VST2 Plugins. The MPC package in dist/ is not changed.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [ "$(uname -s)" != "Darwin" ]; then
  echo "install_mpc_desktop.sh: macOS only" >&2
  exit 1
fi

FOLDER="mpcboy - VST - mpcboy"
PKG="dist/$FOLDER"
SDK_TOOLS="vendor/mpc-plugin-builder-sdk/tools"
[ -d "$PKG" ] || { echo "install_mpc_desktop.sh: $PKG is missing; run scripts/check.sh first" >&2; exit 1; }
[ -f build/params.json ] || { echo "install_mpc_desktop.sh: build/params.json is missing; run scripts/check.sh first" >&2; exit 1; }

echo "== configure + build (preset mac-vst)"
cmake --preset mac-vst
cmake --build --preset mac-vst
SRC="build/mac-vst/mpcboy.vst"
[ -d "$SRC" ] || { echo "install_mpc_desktop.sh: $SRC was not produced" >&2; exit 1; }

STAGE_ROOT="build/mpc-desktop"
STAGE="$STAGE_ROOT/$FOLDER"
rm -rf "$STAGE_ROOT"
mkdir -p "$STAGE_ROOT"
cp -R "$PKG" "$STAGE"

echo "== one .vst per CPU"
for pair in "macOS-arm64:arm64" "macOS-intel64:x86_64"; do
  key="${pair%%:*}"
  arch="${pair##*:}"
  dst="$STAGE/VST/$key/mpcboy.vst"
  mkdir -p "$(dirname "$dst")"
  cp -R "$SRC" "$dst"
  lipo "$SRC/Contents/MacOS/mpcboy" -thin "$arch" -output "$dst/Contents/MacOS/mpcboy"
  # The bundle's own import folder is unused here (the MPC software reads the plugin folder's).
  rm -rf "$dst/Contents/Resources/Content"
  codesign --force --sign - "$dst"
  codesign -v --strict "$dst"
  echo "   $key: $(lipo -archs "$dst/Contents/MacOS/mpcboy")"
done

echo "== plugin.json desktop keys and editor art"
python3 - "$STAGE/plugin.json" <<'PY'
import json, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    pj = json.load(f)
pj["macOS-arm64"] = "VST/macOS-arm64/mpcboy.vst"
pj["macOS-intel64"] = "VST/macOS-intel64/mpcboy.vst"
with open(path, "w", encoding="utf-8", newline="\n") as f:
    json.dump(pj, f)
    f.write("\n")
PY
# With SDK 1.2 the plugin folder is the one that holds plugin.json, so the Mac editor looks for
# its art in <folder>/ui (mpc::pluginFolder() + "/ui").
cp -R "$SRC/Contents/Resources/ui" "$STAGE/ui"

echo "== validate.py on the staged folder (same rule as package_mpc.py)"
python3 "$SDK_TOOLS/validate.py" "$STAGE" --params build/params.json > "$STAGE_ROOT/validate.log" || { cat "$STAGE_ROOT/validate.log"; exit 1; }
python3 - "$STAGE_ROOT/validate.log" <<'PY'
import sys
sys.path.insert(0, "scripts")
import package_mpc
with open(sys.argv[1], encoding="utf-8") as f:
    package_mpc.check_validator_output(f.read())
PY

echo "== install with the SDK's mpc_local.py"
python3 "$SDK_TOOLS/mpc_local.py" install "$STAGE"

cat <<MSG

MPC desktop software (3.10.2 or later):
  1. If it is running: Tools > Rescan External Plugins (otherwise it finds mpcboy at the next start).
  2. On an instrument track, pick mpcboy from the External plugins.
  3. Open its plugin window: it shows either the Game Boy editor from the Live build or the MPC pages
     scaled down (not checked yet on a Mac). The pads and the keyboard play it.
  LSDJ .sav files go in the installed folder's Content/Import (mpc_local.py where shows the folder).
  Re-running this script replaces the installed folder, including Content/Import: keep your own copies.
MSG
