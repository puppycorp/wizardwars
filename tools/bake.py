"""Bake the project's GLBs into the engine's render_packed_mesh vertex layout."""
from pathlib import Path
import io
import json
import struct
import wave
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = Path("target")
VERTEX = np.dtype([("xyz", "<3f"), ("normal", "<3f"), ("uv", "<2f"), ("color", "<u4")])
assert VERTEX.itemsize == 36


def transform(node):
    if "matrix" in node:
        return np.array(node["matrix"]).reshape(4, 4).T
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    rot = np.array([
        [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
        [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
        [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    matrix = np.eye(4)
    matrix[:3, :3] = rot * node.get("scale", [1, 1, 1])
    matrix[:3, 3] = node.get("translation", [0, 0, 0])
    return matrix


class Model:
    def __init__(self, path):
        with path.open("rb") as f:
            magic, version, _, size, _ = struct.unpack("<4s4I", f.read(20))
            assert magic == b"glTF" and version == 2
            self.doc = json.loads(f.read(size))
            self.data = f.read()[8:]

    def array(self, index):
        a = self.doc["accessors"][index]
        view = self.doc["bufferViews"][a["bufferView"]]
        dtype = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        size = np.dtype(dtype).itemsize
        offset = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.ndarray((a["count"], cols), dtype, self.data, offset,
                          (view.get("byteStride", cols * size), size))

    def pose(self, frame=None):
        nodes = [dict(n) for n in self.doc["nodes"]]
        if frame is not None:
            action = self.doc["animations"][0]
            for c in action["channels"]:
                sampler = action["samplers"][c["sampler"]]
                samples = self.array(sampler["output"])
                t = np.searchsorted(self.array(sampler["input"]).ravel(), frame/24 - 0.0001)
                nodes[c["target"]["node"]][c["target"]["path"]] = samples[min(t, len(samples)-1)].astype(float)
        matrices = np.zeros((len(nodes), 4, 4))

        def visit(i, parent):
            matrices[i] = parent @ transform(nodes[i])
            for child in nodes[i].get("children", []):
                visit(child, matrices[i])

        for root in self.doc["scenes"][self.doc["scene"]]["nodes"]:
            visit(root, np.eye(4))
        return matrices

    def colors(self, material, uv):
        mat = self.doc["materials"][material]["pbrMetallicRoughness"]
        if "baseColorTexture" not in mat:
            return np.full(len(uv), material, dtype=np.uint32)
        tex = self.doc["textures"][mat["baseColorTexture"]["index"]]
        view = self.doc["bufferViews"][self.doc["images"][tex["source"]]["bufferView"]]
        start = view.get("byteOffset", 0)
        img = Image.open(io.BytesIO(self.data[start:start+view["byteLength"]])).convert("RGB")
        x, y = ((uv % 1) * img.size).astype(int).T
        r, g, b = np.asarray(img)[y, x].astype(np.uint32).T
        return (r << 16) | (g << 8) | b

    def triangles(self, frame=None):
        matrices = self.pose(frame)
        result = []
        for i, node in enumerate(self.doc["nodes"]):
            if "mesh" not in node:
                continue
            for p in self.doc["meshes"][node["mesh"]]["primitives"]:
                attr = {k: self.array(v) for k, v in p["attributes"].items()}
                m = matrices[i][None, :, :]
                if "skin" in node:
                    skin = self.doc["skins"][node["skin"]]
                    bind = self.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
                    joints = matrices[skin["joints"]] @ bind
                    m = np.einsum("ni,nijk->njk", attr["WEIGHTS_0"], joints[attr["JOINTS_0"]])
                a = np.empty(len(attr["POSITION"]), VERTEX)
                a["xyz"] = np.einsum("nij,nj->ni", m[:, :3, :3], attr["POSITION"]) + m[:, :3, 3]
                a["normal"] = np.einsum("nij,nj->ni", m[:, :3, :3], attr["NORMAL"])
                a["normal"] /= np.maximum(1e-8, np.linalg.norm(a["normal"], axis=1)[:, None])
                a["uv"] = attr["TEXCOORD_0"]
                a["color"] = self.colors(p["material"], a["uv"])
                result.append(a[self.array(p["indices"]).ravel()])
        return np.concatenate(result)


def bake_model(path, dest):
    vertices = Model(path).triangles()
    with dest.open("wb") as out:
        out.write(struct.pack("<QQ", len(vertices), 1))
        out.write(vertices.tobytes())

def bake_text(dest):
    atlas = Image.new("L", (1024, 768))
    draw = ImageDraw.Draw(atlas)
    widths = []
    for row, face in enumerate(("sans-serif:style=Bold", "serif:style=Bold")):
        path = subprocess.check_output(["fc-match", "-f", "%{file}", face], text=True)
        font = ImageFont.truetype(path, 46)
        for i in range(96):
            ch = chr(i+32)
            draw.text((64*(i%16)+4, 384*row+64*(i//16)+48), ch, font=font, fill=255, anchor="ls")
            widths.append(round(font.getlength(ch)))
    dest.write_bytes(bytes(widths) + atlas.tobytes())


def bake(name, inputs, write):
    path = OUT / name
    if not path.exists() or any(p.stat().st_mtime_ns > path.stat().st_mtime_ns for p in inputs + [Path(__file__)]):
        tmp = path.with_suffix(".tmp")
        write(tmp)
        tmp.replace(path)


def bake_sounds():
    """Pack mono WAVs, grouping name-1.wav, name-2.wav, ... as variations."""
    groups = {}
    for src in sorted(Path("assets/sounds").glob("*.wav")):
        name = src.stem.split("-")[0]
        if not name.isalpha() or not name.islower():
            raise ValueError(f"Bad sound name {src}")
        groups.setdefault(name, []).append(src)
    if not groups:
        raise ValueError("Missing game sounds")
    names = ["// Generated by tools/bake.py from assets/sounds/"]
    bank = bytearray()
    for i, (name, sources) in enumerate(groups.items()):
        names.append(f"global SFX_{name.upper()}={i};")
        bank.extend(struct.pack("<Q", len(sources)))
        for src in sources:
            with wave.open(str(src)) as wav:
                if wav.getnchannels() != 1 or wav.getsampwidth() != 2 or not wav.getnframes():
                    raise ValueError(f"Expected mono PCM16 in {src}")
            data = src.read_bytes()
            bank.extend(struct.pack("<Q", len(data)))
            bank.extend(data)
            bank.extend(bytes(-len(data) % 8))
    names.append(f"global SFX_COUNT={len(groups)};")
    for name, data in [("sounds.pack", bank), ("sounds.flex", ("\n".join(names) + "\n").encode())]:
        path = OUT / name
        if not path.exists() or path.read_bytes() != data:
            tmp = path.with_suffix(".tmp")
            tmp.write_bytes(data)
            tmp.replace(path)


if __name__ == "__main__":
    from orc import bake_orc, bake_hit_rig
    from landscape import bake_horizon
    from surfaces import bake_oak, bake_slate
    from turbulence import bake_flow

    bake("horizon.rgba", [Path("tools/landscape.py")], bake_horizon)

    surfaces = [Path("tools/landscape.py"), Path("tools/surfaces.py")]
    bake("slate.rgba", surfaces, bake_slate)
    bake("oak.rgba", surfaces, bake_oak)
    bake("flow.rgba", [Path("tools/turbulence.py")], bake_flow)
    orc = Path("assets/orkki.glb")
    bake("orkki.mesh", [orc, Path("tools/orc.py")], lambda dest: bake_orc(Model(orc), dest, VERTEX))
    mesh = OUT / "orkki.mesh"
    bake("orc-joints.flex", [mesh, Path("tools/orc.py")], lambda dest: bake_hit_rig(mesh, dest, VERTEX))
    for name in ("ak47", "katana"):
        source = Path("assets", name + ".glb")
        bake(name + ".mesh", [source], lambda dest: bake_model(source, dest))
    bake("font.atlas", [], bake_text)
    bake_sounds()
