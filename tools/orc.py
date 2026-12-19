"""Bake the orc's walk and two planted attacks as skeletal poses at 60 Hz."""
import struct

import numpy as np


def turn(axis, degrees):
    i, j = (axis + 1) % 3, (axis + 2) % 3
    r = np.eye(3)
    s, c = np.sin(np.radians(degrees)), np.cos(np.radians(degrees))
    r[i, i] = r[j, j] = c
    r[j, i], r[i, j] = s, -s
    return r


def unit(v):
    return v / np.linalg.norm(v)


def align(a, b):
    # Shortest rotation between two directions (neither leg flips over).
    a, b = unit(a), unit(b)
    x, y, z = np.cross(a, b)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + k + k @ k / (1 + a @ b)


def ease(t, start, end):
    u = min(1., max(0., (t - start) / (end - start)))
    return u * u * (3 - 2 * u)


class Orc:
    def __init__(self, model):
        self.nodes = model.doc["nodes"]
        self.joints = {n["name"]: i for i, n in enumerate(self.nodes)}
        self.rest = model.pose(55)

    def rotate(self, joint, rotation):
        """Rotate an entire joint subtree about its current pivot."""
        pivot = self.m[joint, :3, 3].copy()

        def move(i):
            m = self.m[i]
            m[:3, 3] = pivot + rotation @ (m[:3, 3] - pivot)
            m[:3, :3] = rotation @ m[:3, :3]
            for child in self.nodes[i].get("children", []):
                move(child)
        move(joint)

    def plant(self, side):
        # Two-bone leg IK keeps each ankle on its original footprint as the
        # pelvis sinks. Undo the accumulated hip/knee rotation at the foot.
        hip, knee, foot = (self.joints[j + side] for j in ("thigh", "shin", "foot"))
        h, k, f = self.m[[hip, knee, foot], :3, 3]
        target = self.rest[foot, :3, 3]
        a, b = np.linalg.norm(h - k), np.linalg.norm(k - f)
        d = np.linalg.norm(target - h)
        front = (target - h) / d
        along = (a * a + d * d - b * b) / (2 * d)
        pole = np.array([0.38 if side == ".L" else -0.38, 0, -1.])
        bend = unit(pole - front * (front @ pole))
        joint = h + front * along + bend * np.sqrt(max(0, a * a - along * along))
        upper = align(k - h, joint - h)
        lower = align(f - k, target - joint)
        self.rotate(hip, upper)
        self.rotate(knee, lower @ upper.T)
        self.rotate(foot, lower.T)

    def arm(self, side, torso, weight, upper, lower):
        parent = torso
        for bone, end, angles in (("upper_arm", "forearm", upper), ("forearm", "hand", lower)):
            i, j = self.joints[bone + side], self.joints[end + side]
            x, y, z = unit(self.rest[j, :3, 3] - self.rest[i, :3, 3])
            rest = np.degrees([np.arctan2(-z, -y), np.arcsin(x), 0])
            lift, spread, yaw = rest + weight * (np.array(angles) - rest)
            initial = turn(0, rest[0]) @ turn(2, rest[1])
            absolute = turn(1, yaw) @ turn(0, lift) @ turn(2, spread) @ initial.T
            self.rotate(i, absolute @ parent.T)
            parent = absolute

    def attack(self, slam, t):
        self.m = self.rest.copy()
        if slam:
            # Load the knees, lift both fists, snap down, hold and rise.
            load = ease(t, 0, 12) - ease(t, 12, 31)
            up = ease(t, 7, 33)
            fall = ease(t, 36, 45)
            recover = ease(t, 55, 87)
            weight = ease(t, 0, 13) * (1 - recover)
            # Sink on contact, rebound through the shoulders and then
            # push off the planted feet. Keep the impact at tick 45.
            settle = ease(t, 45, 50) - ease(t, 50, 56)
            drop = 0.21 * load + 0.45 * fall - 0.076 * settle
            pitch, yaw = -24 * load + 19 * up - 99 * fall + 6 * settle, 0
            shift, drive = 0, 0.40 * fall - 0.052 * settle
        else:
            # Load the right shoulder and follow the hook around the hips.
            wind = ease(t, 0, 25)
            swing = ease(t, 27, 44)
            recover = ease(t, 44, 69)
            weight = wind * (1 - recover)
            drop = 0.18 * wind + 0.12 * np.sin(swing * np.pi)
            pitch, yaw = -8 * wind - 18 * swing, -52 * wind + 113 * swing
            shift, drive = -0.084 * wind + 0.161 * swing, 0.11 * swing
        drop *= 1 - recover
        self.m[:, :3, 3] += (shift * (1 - recover), -drop, -drop * 0.52 - drive * (1 - recover))
        torso = turn(1, yaw * (1 - recover)) @ turn(0, pitch * (1 - recover))
        self.rotate(self.joints["spine.001"], torso)
        self.rotate(self.joints["spine.004"], turn(0, -0.54 * pitch * (1 - recover)) @
                    turn(1, -0.72 * yaw * (1 - recover)))
        for side, sign in ((".L", 1), (".R", -1)):
            self.plant(side)
            if slam:
                upper = (34 + 104 * up - 99 * fall, sign * (53 - 30 * up), 0)
                lower = (71 + 113 * up - 158 * fall, -sign * 21, 0)
            elif side == ".R":
                upper = (61 + 17 * swing, -21, 95 - 161 * swing)
                lower = (102 - 27 * swing, 13, 69 - 159 * swing)
            else:
                upper = (48 - 72 * swing, 43, -30)
                lower = (102 - 87 * swing, -23, 12)
            self.arm(side, torso, weight, upper, lower)
        return self.m


def armour(rig, joints, vertex_type):
    """Rigid pieces attached to the existing skeleton, in its bind space."""
    leather, steel, brass, bone, hide, mail = range(3, 9)
    batch = []

    def rings(joint, part, center, axis, profile, sides=12, tattered=False):
        # A profile consists of distance along the bone and two radii.
        # Keep the forged facets sharp by deriving a normal per triangle.
        direction = unit(np.array(axis))
        guide = np.eye(3)[np.argmin(np.abs(direction))]
        u = unit(guide - direction * (direction @ guide))
        v = np.cross(direction, u)
        theta = np.arange(sides)[:, None] * (2 * np.pi / sides)
        rows = np.stack([center + direction * t + u * a * np.cos(theta) + v * b * np.sin(theta)
                         for t, a, b in profile])
        if tattered:
            rows[0, :, 1] -= .055 * (1 + np.cos(theta[:, 0] * 8.0))
        p, q = rows[:-1], rows[1:]
        r, s = np.roll(p, -1, axis=1), np.roll(q, -1, axis=1)
        tris = np.stack([p, r, s, p, s, q], axis=2).reshape(-1, 3, 3)
        normals = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        lengths = np.linalg.norm(normals, axis=1)
        valid = lengths > 1e-8
        vertices = np.zeros((valid.sum(), 3), vertex_type)
        vertices["xyz"] = tris[valid]
        vertices["normal"] = (normals[valid] / lengths[valid, None])[:, None, :]
        vertices["color"] = part | (joints.index(rig.joints[joint]) << 8)
        vertices["uv"][:, :, 0] = 4095
        batch.append(vertices.ravel())

    # The skirt follows the pelvis, the torso can fold over the waist.
    up = (0, 1, 0)
    rings("spine", hide, (0, 0, .068), up,
          [(.20, .64, .62), (.42, .61, .59), (.76, .55, .565)], 32, True)
    rings("spine", leather, (0, 0, .064), up,
          [(.64, .55, .562), (.66, .584, .58), (.85, .56, .57), (.875, .54, .52)], 24)
    for y in (.665, .84):
        rings("spine", brass, (0, y, .064), up, [(0, .589, .588), (.022, .589, .588)], 24)
    rings("spine", brass, (0, .763, -.5), (0, 0, -1),
          [(0, .165, .14), (.055, .165, .14), (.08, .121, .095), (.08, 0, 0)], 8)
    rings("spine", steel, (0, .763, -.578), (0, 0, -1),
          [(0, .105, .078), (.046, 0, 0)], 6)
    for suffix, sign in ((".L", 1), (".R", -1)):
        # Bracers, closed fists, four separate knuckles and a thumb.
        arm, hand = "forearm" + suffix, "hand" + suffix
        axis = (sign, 0, 0)
        center = (0, 1.54, .196)
        rings(arm, leather, center, axis, [(1.135, .23, .274), (1.58, .198, .236)])
        rings(arm, steel, center, axis,
              [(1.16, .238, .28), (1.21, .258, .296), (1.455, .21, .261), (1.5, .2, .245)])
        for at, r in ((1.135, .25), (1.514, .22)):
            rings(arm, brass, center, axis, [(at, r, r + .042), (at + .043, r, r + .042)])
        rings(hand, leather, (0, 1.537, .143), axis,
              [(1.54, .173, .198), (1.775, .213, .22), (2.038, .202, .211), (2.16, .136, .175), (2.17, 0, 0)])
        for f in range(4):
            rings(hand, mail, (0, 1.508, .001 + f * .094), axis,
                  [(1.935, .112, .06), (2.144, .141, .057), (2.23 - .013 * f, .088, .048), (2.245 - .013 * f, 0, 0)], 8)
        rings(hand, leather, (1.84 * sign, 1.53, -.018), (sign, -.36, 0),
              [(0, .106, .103), (.23, .117, .105), (.31, 0, 0)], 8)
        # Ivory tusks sit outside the mouth and turn with the jaw.
        rings("face", bone, (.094 * sign, 1.859, -.658), (.145 * sign, 1, -.21),
              [(0, .05, .052), (.081, .046, .048), (.216, 0, 0)], 9)
        # Overlapping plate and padded shoulder. Bind to the upper arm
        # so the rim and rivets move together through the hook.
        joint = "upper_arm" + suffix
        pad = (sign * .598, 1.578, .155)
        rings(joint, steel, pad, up,
              [(-.022, .365, .368), (.133, .344, .35), (.314, .248, .242), (.376, .09, .11), (.39, 0, 0)])
        rings(joint, brass, pad, up, [(-.042, .37, .373), (.006, .37, .373)])
        for offset in (-1, 0, 1):
            rings(joint, bone, (sign * .71, 1.842, .155 + offset * .16),
                  (sign * .53, 1, offset * .53), [(0, .088, .09), (.13, .060, .053),
                  (.332 - abs(offset) * .09, 0, 0)], 7)
    return np.concatenate(batch)


def group_triangles(vertices):
    """Keep contiguous ranges for the body, head and arms of the original mesh."""
    ids = (vertices["color"][:, None] >> np.array([8, 14, 20, 26])) & 63
    a, b = vertices["uv"].astype(np.uint32).T
    weights = np.array([a & 4095, a >> 12, b & 4095, b >> 12]).T
    groups = np.zeros(len(vertices), np.uint32)
    for part, joints in enumerate(((4, 5, 6, 7, 30), (9, 10, 11), (13, 14, 15)), 1):
        member = (weights * np.isin(ids, joints)).sum(axis=1) * 2 > weights.sum(axis=1)
        if part > 1:
            member &= np.abs(vertices["xyz"][:, 0]) > .22
        groups[member] = part
    triangles = groups.reshape(-1, 3)
    region = triangles.max(axis=1)
    assert ((triangles == 0) | (triangles == region[:, None])).all()
    # Keep the per-vertex membership at the seam. A neighbouring vertex
    # with a torso weight must stay attached when its triangle gets split.
    assert (vertices["color"] & 255).max() < 16
    vertices["color"] |= groups << 4
    return vertices.reshape(-1, 3)[np.argsort(region, kind="stable")].ravel()


def bake_orc(model, dest, vertex_type):
    """Use one packed mesh plus 32 affine joint transforms per pose."""
    rig = Orc(model)
    skin = model.doc["skins"][0]
    bind = model.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    assert len(bind) == len(skin["joints"]) <= 32
    mesh = []
    for p in model.doc["meshes"][0]["primitives"]:
        attributes = {k: model.array(v) for k, v in p["attributes"].items()}
        a = np.empty(len(attributes["POSITION"]), vertex_type)
        a["xyz"] = attributes["POSITION"]
        a["normal"] = attributes["NORMAL"]
        # Curl the extended fingertips inside the closed gauntlets.
        x = a["xyz"][:, 0]
        x -= .72 * np.sign(x) * np.maximum(np.abs(x) - 1.85, 0)
        # Four 6-bit joint IDs share the material word. Each UV channel
        # holds two 12-bit weights exactly representable in a float32.
        ids = attributes["JOINTS_0"].astype(np.uint32)
        assert ids.max() < len(bind) and p["material"] < 256
        a["color"] = p["material"] | (ids << np.array([8, 14, 20, 26], np.uint32)).sum(axis=1)
        w = np.rint(attributes["WEIGHTS_0"] * 4095)
        assert (w.sum(axis=1) > 0).all()
        a["uv"] = w[:, ::2] + w[:, 1::2] * 4096
        mesh.append(a[model.array(p["indices"]).ravel()])
    mesh.append(armour(rig, skin["joints"], vertex_type))
    vertices = group_triangles(np.concatenate(mesh))
    walk = range(40, 100)
    # Three poses per simulation tick for high refresh displays. The
    # third pose is the exact simulation endpoint on both impact ticks.
    samples = 3
    clips = ((True, 87), (False, 69))
    palette = np.zeros((32, 3, 4), dtype="<f4")
    with dest.open("wb") as out:
        out.write(struct.pack("<QQ", len(vertices), len(walk) + samples * sum(n for _, n in clips)))
        out.write(vertices.tobytes())

        def pose(matrices, floor, scale):
            joints = matrices[skin["joints"]] @ bind
            joints[:, 1, 3] -= floor
            palette[:len(bind)] = joints[:, :3] * scale
            assert np.isfinite(palette).all()
            out.write(palette.tobytes())

        for frame in walk:
            height = model.triangles(frame)["xyz"][:, 1]
            pose(model.pose(frame), height.min(), 2.15 / np.ptp(height))
        # Fixed scale during attacks so a raised hand never shrinks the body.
        height = model.triangles(55)["xyz"][:, 1]
        for slam, length in clips:
            for t in range(1, length * samples + 1):
                pose(rig.attack(slam, t / samples), height.min(), 2.15 / np.ptp(height))


def bake_hit_rig(mesh, dest, vertex_type):
    """Embed millimetre landmarks from the GPU palettes, including on headless hosts."""
    with mesh.open("rb") as source:
        vertices, frames = struct.unpack("<QQ", source.read(16))
        mesh_data = np.fromfile(source, vertex_type, count=vertices)
        poses = np.fromfile(source, "<f4").reshape(frames, 32, 3, 4)
    regions = ((mesh_data["color"] >> 4) & 15).reshape(-1, 3).max(axis=1)
    offsets = np.searchsorted(regions, range(1, 5)) * 3

    # Bind-space centres of the flesh inside the armour.
    markers = [
        (0, 0, .48, .07), (3, 0, 1.33, -.03),        # hips, chest
        (4, 0, 1.73, -.13), (6, 0, 1.99, -.21),     # neck
        (7, 0, 2.08, -.41),                         # skull
    ]
    for arm, sign in ((9, 1), (13, -1)):
        markers.extend([
            (arm, sign * .43, 1.61, .155), (arm + 1, sign * .93, 1.57, .20),
            (arm + 1, sign * 1.60, 1.54, .145), (arm + 2, sign * 2.04, 1.53, .14),
        ])
    for leg, sign in ((20, 1), (25, -1)):
        markers.extend([
            (leg, sign * .31, .56, .025), (leg + 1, sign * .39, .11, .036),
            (leg + 2, sign * .36, -.78, -.04),
        ])
    indices = [m[0] for m in markers]
    points = np.array([(*m[1:], 1) for m in markers])
    xyz = np.einsum("fnij,nj->fni", poses[:, indices], points)
    mm = np.rint(xyz * 1000).astype(int)
    assert np.abs(mm).max() < 4000
    # Fixed-width decimal keeps the generated source portable and lets the
    # simulation read any pose directly, without a mesh or a float decoder.
    data = "".join(f"{v + 4000:04d}" for v in mm.ravel())
    # The axes take a world-space slice normal back to bind space. The
    # slant of the cut then follows that arm through the rest of the clip.
    axes = poses[:, (9, 10, 13, 14), :, :3].transpose(0, 1, 3, 2)
    axes = np.rint(axes / np.linalg.norm(axes, axis=3, keepdims=True) * 1000).astype(int)
    axes_data = "".join(f"{v + 4000:04d}" for v in axes.ravel())
    dest.write_text(
        "// Generated by tools/orc.py from the skinned mesh.\n"
        f"global orc_points={len(markers)};\n"
        f'fn orc_frame_points(i) {{return "{data}"+i*{len(markers) * 12};}}\n'
        f'fn orc_arm_axes(i,j) {{return "{axes_data}"+i*144+j*36;}}\n'
        "fn orc_region(part) {\n"
        + "".join(f"    if part=={i} {{return {n};}}\n" for i, n in enumerate(offsets, 1))
        + "    return 0;\n}\n"
    )
