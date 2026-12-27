#!/bin/sh
# Build Torca inside the upstream Blood monorepo (v0.0.25) so pkg/ui is a
# workspace member: only then does the BLOOD_CC wgpu wrapper work (fetched
# external packages refuse headers outside their package root).
# Requires: git, clang, wgpu-native v29 (downloaded here), Wayland/XCB/xkbcommon
# dev headers and a Vulkan driver for the screenshot step.
set -eu
MONO="${MONO:-$PWD/.mono-blood}"
if [ ! -d "$MONO/.git" ]; then
  git clone --depth 1 --branch v0.0.25 https://github.com/anomalyco/blood.git "$MONO"
fi
mkdir -p "$MONO/apps/torca" "$MONO/pkg/orbitcore"
cp app/*.blood "$MONO/apps/torca/"
cp core/*.blood "$MONO/pkg/orbitcore/"
sed -i 's/namespace bterm/namespace torca/' "$MONO"/apps/torca/*.blood
python3 - "$MONO" <<'PY'
import pathlib, sys
mono = pathlib.Path(sys.argv[1])
t = (mono / "apps/bterm/package.blood").read_text()
t = t.replace('"bterm"', '"torca"').replace('"bterm.main"', '"torca.main"')
t = t.replace("apps/bterm/", "apps/torca/").replace('name: "bterm"', 'name: "torca"')
t = t.replace('Dep { name: "toml" }', 'Dep { name: "toml" }\n        Dep { name: "orbitcore", caps: [.Process] }')
(mono / "apps/torca/package.blood").write_text(t)
(mono / "pkg/orbitcore/package.blood").write_text(
    'Package {\n    name: "orbitcore"\n    version: "0.1.0"\n    deps: [\n        Dep { name: "toml" }\n    ]\n}\n')
PY
mkdir -p "$HOME/.local/wgpu-native"
if [ ! -f "$HOME/.local/wgpu-native/lib/libwgpu_native.so" ]; then
  curl -fsSL -o wgpu.zip https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip
  unzip -q -o wgpu.zip -d "$HOME/.local/wgpu-native"
fi
printf '#!/bin/sh\nprefix="$HOME/.local/wgpu-native"\nexec clang -DUI_LINUX_HAS_WGPU=1 -I"$prefix/include" -I/usr/include/harfbuzz -I/usr/include/freetype2 -L"$prefix/lib" -Wl,-rpath,"$prefix/lib" "$@"\n' > wgpu-cc
chmod +x wgpu-cc
cd "$MONO"
BLOOD_CC="$OLDPWD/wgpu-cc" blood build --dev torca.main -o torca-bin
./torca-bin --version
echo "--- ICDs available ---"; ls /usr/share/vulkan/icd.d/ || true
echo "--- vulkaninfo summary ---"; vulkaninfo --summary 2>&1 | head -n 30 || true
shot() { xvfb-run -a ./torca-bin --demo --screenshot "$OLDPWD/torca-demo.png"; }
VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json LIBGL_ALWAYS_SOFTWARE=1 shot && exit 0 || true
echo "--- retry with GL backend ---"
WGPU_BACKEND=gl LIBGL_ALWAYS_SOFTWARE=1 shot && exit 0 || true
echo "--- retry with default backend selection ---"
LIBGL_ALWAYS_SOFTWARE=1 shot && exit 0 || true
echo "--- retry under weston headless (Wayland) ---"
export XDG_RUNTIME_DIR=/tmp/xdg-runtime
mkdir -p "$XDG_RUNTIME_DIR"
weston --backend=headless-backend.so --socket=wayland-0 --idle-time=0 >weston.log 2>&1 &
WPID=$!
sleep 3
cat weston.log || true
WAYLAND_DISPLAY=wayland-0 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json LIBGL_ALWAYS_SOFTWARE=1 ./torca-bin --demo --screenshot "$OLDPWD/torca-demo.png" && exit 0 || true
kill $WPID || true
echo "--- final retry: verbose ---"
RUST_LOG=debug VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json LIBGL_ALWAYS_SOFTWARE=1 shot
