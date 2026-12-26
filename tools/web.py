"""Build the standalone browser client and room server in target/web."""
import gzip
import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess
import zlib

import numpy as np

from bake import VERTEX

target = Path("target")
out = target / "web"
out.mkdir(exist_ok=True)
files = {}
resources = {}


def public(name, compress=True, resource=False):
    path = out / name
    data = path.read_bytes()
    files[name] = {"gzip": compress, "tag": hashlib.sha256(data).hexdigest()[:20]}
    if resource:
        resources[name] = {"size": len(data), "crc": zlib.crc32(data)}
    if compress:
        packed = out / (name + ".gz")
        if not packed.exists() or packed.stat().st_mtime_ns < path.stat().st_mtime_ns:
            packed.write_bytes(gzip.compress(data, compresslevel=6, mtime=0))


def asset(name, bake=None):
    source, dest = target / name, out / name
    if not dest.exists() or dest.stat().st_mtime_ns < max(source.stat().st_mtime_ns, Path(__file__).stat().st_mtime_ns):
        if bake:
            bake(source, dest)
        else:
            shutil.copyfile(source, dest)
    public(name, resource=True)


def landscape(source, dest):
    # These four independent channels include slope and wear. Average each
    # directly, without a colour conversion or premultiplying by alpha.
    width = 6144 if source.stem == "horizon" else 1024
    rgba = np.fromfile(source, np.uint8).reshape(-1, 2, width // 2, 2, 4)
    ((rgba.sum((1, 3), dtype=np.uint16) + 2) // 4).astype(np.uint8).tofile(dest)


def rifle(source, dest):
    # The 41 MB first-person source has many subpixel triangles. Cluster
    # nearby positions, keeping the original per-corner normals and colours.
    vertices = np.fromfile(source, VERTEX, offset=16)
    xyz = vertices["xyz"]
    scale = 160 / np.ptp(xyz, axis=0).max()
    cells = np.rint(xyz * scale).astype(np.int32)
    _, indices, groups = np.unique(cells, axis=0, return_index=True, return_inverse=True)
    xyz[:] = xyz[indices][groups.ravel()]
    tri = groups.reshape(-1, 3)
    keep = (tri != np.roll(tri, 1, axis=1)).all(axis=1)
    result = vertices.reshape(-1, 3)[keep].ravel()
    dest.write_bytes(struct.pack("<QQ", len(result), 1) + result.tobytes())


subprocess.run([target / "flex", "--platform", "web/client.flex", "--target", "wasm32",
                "wizardwars.seta", "-o", out / "game.wasm"], check=True)
public("game.wasm", resource=True)
stages = {}
sources = sorted(Path("game/shaders").glob("*.seta"))
sources.append(Path("flexscript/libs/physics/fluids/plume-fragment.seta"))
for path in sources:
    dest = target / (path.stem + ".glsl-es")
    subprocess.run([target / "flex", "--target", "glsl-es", path, "-o", dest], check=True)
    stages[path.stem] = dest.read_text()
(out / "shaders.json").write_text(json.dumps(stages, separators=(",", ":")))
public("shaders.json", resource=True)
for name in ("font.atlas", "katana.mesh", "orkki.mesh", "flow.rgba", "sounds.pack"):
    asset(name)
for name in ("horizon.rgba", "slate.rgba", "oak.rgba"):
    asset(name, landscape)
asset("ak47.mesh", rifle)
# Verify decoded bytes independently of each response's headers and cache.
(out / "resources.mjs").write_text("export default " + json.dumps(resources) + ";\n")
public("resources.mjs")
for src in sorted(Path("web").iterdir()):
    if src.suffix not in (".mjs", ".css", ".html", ".svg", ".woff2", ".webp"):
        continue
    shutil.copyfile(src, out / src.name)
    if src.name not in ("server.mjs", "rooms.mjs"):
        public(src.name, src.suffix not in (".woff2", ".webp"))
(out / "files.json").write_text(json.dumps(files) + "\n")
size = sum((out / (name + (".gz" if info["gzip"] else ""))).stat().st_size for name, info in files.items())
print(f"Built {out} ({size / 1e6:.2f} MB over HTTP)")
