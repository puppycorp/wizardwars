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
target/webgpu-fixture orc >target/orc.bin
target/webgpu-fixture slash >target/slash.bin
target/webgpu-fixture tumble >target/tumble.bin
target/webgpu-fixture burning >target/burning.bin
target/webgpu-fixture fracture >target/fracture.bin
target/webgpu-fixture sever >target/sever.bin
target/webgpu-fixture caught >target/caught.bin
target/webgpu-fixture hunt >target/hunt.bin
target/webgpu-fixture ward >target/ward.bin
target/webgpu-fixture frost >target/frost.bin
target/webgpu-fixture dungeon >target/dungeon.bin
target/webgpu-fixture vault >target/vault.bin
target/webgpu-fixture gallery >target/gallery.bin
target/webgpu-fixture collapse >target/collapse.bin
target/webgpu-fixture cut >target/cut.bin
target/webgpu-fixture nick >target/nick.bin
target/webgpu-fixture inferno >target/inferno.bin
cp tests/webgpu.mjs "$dir/"
node "$dir/webgpu.mjs" blade
node "$dir/webgpu.mjs" orc
node "$dir/webgpu.mjs" slash
node "$dir/webgpu.mjs" tumble
node "$dir/webgpu.mjs" burning
node "$dir/webgpu.mjs" fracture
node "$dir/webgpu.mjs" sever
node "$dir/webgpu.mjs" caught
node "$dir/webgpu.mjs" hunt
node "$dir/webgpu.mjs" ward
node "$dir/webgpu.mjs" frost
node "$dir/webgpu.mjs" dungeon
node "$dir/webgpu.mjs" vault
node "$dir/webgpu.mjs" gallery
node "$dir/webgpu.mjs" collapse
node "$dir/webgpu.mjs" cut
node "$dir/webgpu.mjs" nick
node "$dir/webgpu.mjs" inferno
python3 - <<'PY'
from PIL import Image
import numpy as np

for sample in ("orc", "blade", "slash", "tumble", "burning", "fracture", "sever", "caught", "hunt", "ward", "frost", "dungeon", "vault", "gallery", "collapse", "cut", "nick", "inferno"):
    gl = np.asarray(Image.open(f"target/{sample}-gl.png").convert("RGB"), dtype=np.int16)
    wgpu = np.fromfile(f"target/{sample}-wgpu.rgba", dtype=np.uint8).reshape((720, 1280, 4))
    Image.fromarray(wgpu).convert("RGB").save(f"target/{sample}-wgpu.png")
    error = np.abs(gl - wgpu[:, :, :3])
    # Allow for font filtering, derivative, rasterization and depth precision differences.
    assert error.mean() < 3 and (error.max(axis=2) > 24).mean() < .05, error.mean()
    assert error[:200].mean() < 3 and error[638:].mean() < 4, "Sky or HUD mismatch"
    if sample == "blade":
        r, g, b = wgpu[330:455, 565:640, :3].astype(np.int16).transpose(2, 0, 1)
        assert (b - r > 65).sum() > 350, "The equipped blade is missing"
    elif sample == "slash":
        r, g, b = wgpu[350:480, 580:738, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r < 190) & (g > 210) & (b > 225)).sum() > 180, "Missing sword trail"
        assert error[295:530, 420:860].mean() < 3, "Trail mismatch"
    elif sample == "ward":
        assert error[330:620, 340:690].mean() < 4, "Shield face mismatch"
        r, g, b = wgpu[340:565, :, :3].astype(np.int16).transpose(2, 0, 1)
        gold = (r > 226) & (g > 203) & (b < 170)
        blue = (r < 138) & (g > 120) & (b > 175) & (b > r + 86)
        assert gold[:, 495:545].sum() > 100, "Missing parry centre"
        assert min(blue[:, 400:480].sum(), blue[:, 545:635].sum()) > 300, "Missing shield wing"
    elif sample == "hunt":
        assert error[130:610, 190:1110].mean() < 4, "Boss or debris mismatch"
        r, g, b = wgpu[410:578, 180:1130, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r > 235) & (g > 151) & (b < 155)).sum() > 6100, "Missing shockwave"
    elif sample == "frost":
        assert error[270:530, 545:750].mean() < 4, "Frost mismatch"
        # Sample the lower coat below the spray and the patch of paving
        # to its right. These come from separate uniform and texture paths.
        r, g, b = wgpu[448:493, 566:605, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((b - r > 21) & (g > 126) & (g - r > 7)).sum() > 860, "Missing frost on the robe"
        r, g, b = wgpu[493:526, 608:657, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((b - r > 21) & (g > 126) & (g - r > 7)).sum() > 115, "Missing frost on the floor"
    elif sample == "vault":
        assert error[40:510, 210:1070].mean() < 4, "Vault masonry mismatch"
        # Check each sconce separately from the brass on the four stairs.
        for x in (549, 709):
            r, g, b = wgpu[309:361, x-19:x+19, :3].astype(np.int16).transpose(2, 0, 1)
            assert ((r > 225) & (g > 150) & (b < 160)).sum() > 170, "Vault lamp missing"
    elif sample == "gallery":
        assert error[130:610, 190:1110].mean() < 4, "Gallery, balcony or bridge mismatch"
        r, g, b = wgpu[120:365, 530:1010, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((b - r > 70) & (g > 155)).sum() > 1400, "Upper gallery lighting missing"
    elif sample == "collapse":
        assert error[180:600, 360:985].mean() < 4, "Falling masonry, boards or dust mismatch"
    elif sample == "inferno":
        assert error[130:610, 190:1110].mean() < 4, "Fire or depth clipping mismatch"
        r, g, b = wgpu[300:490, 340:790, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r > 235) & (g > 151) & (b < 155)).sum() > 9000, "Missing hot core"
    elif sample == "dungeon":
        assert error[40:160, 340:940].mean() < 3, "Dungeon ceiling mismatch"
        assert error[160:610, 200:1080].mean() < 4, "Dungeon masonry mismatch"
    elif sample == "cut":
        assert error[190:650, 490:940].mean() < 4, "Cut surface or loose arm mismatch"
        r, g, b = wgpu[320:410, 811:920, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r > 60) & (r > g * 3) & (r > b * 2)).sum() > 145, "Missing cut cap"
    elif sample == "nick":
        assert error[255:496, 566:742].mean() < 4, "Bracer nick mismatch"
        r, g, b = wgpu[255:496, 566:742, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r > 190) & (g > 165) & (b > 110) & (r > b + 40)).sum() > 500, "Missing bright metal nick"
        assert ((r < 32) & (g < 28) & (b < 28)).sum() > 1500, "Missing nick groove"
    elif sample in ("burning", "fracture"):
        assert error[210:560, 440:850].mean() < 4, "Impact pose or coating mismatch"
        r, g, b = wgpu[215:518, 439:823, :3].astype(np.int16).transpose(2, 0, 1)
        if sample == "burning":
            assert ((r > 228) & (g > 88) & (b < 115) & (r > g + 18)).sum() > 2700, "Missing fire on robes"
        else:
            assert ((b > 189) & (b > r + 55) & (g > 130)).sum() > 3100, "Missing ice fracture"
    elif sample == "sever":
        assert error[95:588, 340:948].mean() < 4, "Detached geometry mismatch"
        r, g, b = wgpu[98:205, 630:843, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r > 60) & (r > g * 2) & (b > g)).sum() > 900, "Missing flying red hat"
    elif sample == "caught":
        assert error[232:430, 380:978].mean() < 4, "Held forearm and Gravity tether mismatch"
        r, g, b = wgpu[232:430, 380:978, :3].astype(np.int16).transpose(2, 0, 1)
        tether = (r > 200) & (b > 215) & (b - g > 35)
        assert tether.any(axis=0).sum() > 265, "Missing Gravity link to the held part"
    elif sample == "tumble":
        assert error[180:520, 445:855].mean() < 4, "Ragdoll skinning mismatch"
    elif sample == "orc":
        assert error[240:560, 535:725].mean() < 4, "Orc pose or Firebolt mismatch"
        r, g, b = wgpu[500:620, 400:690, :3].astype(np.int16).transpose(2, 0, 1)
        assert ((r > 235) & (g > 151) & (b < 155)).sum() > 1700, "Slam warning is missing"
    else:
        raise AssertionError(f"No visual check defined for {sample}")
    print(f"{sample} OpenGL / WebGPU mean absolute RGB error {error.mean():.3f} / 255")
PY
