#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
unset WAYLAND_DISPLAY DISPLAY
export SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy
dir=target/verify-webgpu
if [ ! -d "$dir/node_modules/webgpu" ]; then
    echo "Install the optional test dependency with npm install --prefix $dir --no-save webgpu@0.6.2" >&2
    exit 1
fi
target/flex --platform tests/webgpu.flex wizardwars.seta -o target/webgpu-fixture
target/webgpu-fixture >target/blade.bin
cp tests/webgpu.mjs "$dir/"
node "$dir/webgpu.mjs"
python3 - <<'PY'
from PIL import Image
import numpy as np

gl = np.asarray(Image.open("target/blade-gl.png").convert("RGB"), dtype=np.int16)
wgpu = np.fromfile("target/blade-wgpu.rgba", dtype=np.uint8).reshape((720, 1280, 4))
Image.fromarray(wgpu).convert("RGB").save("target/blade-wgpu.png")
error = np.abs(gl - wgpu[:, :, :3])
# Allow for font filtering, derivative, rasterization and depth precision differences.
assert error.mean() < 3 and (error.max(axis=2) > 24).mean() < .05, error.mean()
assert error[:200].mean() < 3 and error[638:].mean() < 4, "Sky or HUD mismatch"
r, g, b = wgpu[330:455, 565:640, :3].astype(np.int16).transpose(2, 0, 1)
assert (b - r > 65).sum() > 350, "The equipped blade is missing"
print(f"OpenGL / WebGPU mean absolute RGB error {error.mean():.3f} / 255")
PY
