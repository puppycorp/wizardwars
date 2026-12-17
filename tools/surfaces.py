"""Periodic material samples. RG is slope, B is value, A is broad wear.

The higher frequencies are filtered by the GPU's mip chain. All scale,
masonry joints, lighting and weathering are evaluated by SetaScript.
"""
import numpy as np

from landscape import field, unit


SIZE = 1024


def noise(rng, x, y=None):
    return field(rng, (SIZE, SIZE), x, y or x)


def f_bm(rng, scale, falloff, levels):
    return sum(noise(rng, scale << i) * falloff**i for i in range(levels))


def pack(path, height, pigment, wear):
    def slope(axis):
        return .5 + np.roll(height, -1, axis) - np.roll(height, 1, axis)
    texels = np.stack((slope(1), slope(0), pigment, wear), axis=2)
    np.rint(unit(texels)*255).astype(np.uint8).tofile(path)


def bake_slate(path):
    rng = np.random.default_rng(907)
    bed = f_bm(rng, 6, .59, 8)
    grit = f_bm(rng, 48, .74, 5)
    flake = noise(rng, 132, 75)
    pores = unit(-1.28 - noise(rng, SIZE) - .36*flake)
    veins = np.abs(f_bm(rng, 9, .51, 6) + .093 * grit)
    seams = unit(1 - 14 * veins) * unit(grit + .4)
    cleft = unit(4 * bed + 1.7 * flake + .23 * grit)
    height = .54*bed + .044*grit + .076*cleft - .19*pores - .11*seams
    value = .49 + .069*bed + .074*grit + .042*cleft - .215*pores - .23*seams
    pack(path, height, value, .5 + .186*bed)


def bake_oak(path):
    rng = np.random.default_rng(3456)
    y, x = np.indices((SIZE, SIZE), dtype=np.float32) / SIZE
    knots = np.zeros_like(x)
    u = x + .008*noise(rng, 13, 4) + .0021*noise(rng, 37, 7)
    for k in range(13):
        dx = (x - (k%4+.5)/4 + .054*rng.uniform(-1, 1) + .5) % 1 - .5
        dy = (y - rng.random() + .5) % 1 - .5
        dist = np.sqrt((dx*1.52)**2 + dy*dy)
        u -= dx * np.exp(-dist*dist*360)
        knots += np.exp(-dist*dist*2400) * (.8 + .29*np.cos(670*dist))
    # Bend the fibres around knots before taking gradients.
    offset = np.rint(u*SIZE).astype(int) % SIZE
    rows = np.arange(SIZE)[:, None]
    coarse = noise(rng, 63, 5)[rows, offset]
    rings = (.5 + .5*np.cos(872*u + 3*coarse))**3
    grain = noise(rng, 214, 11)[rows, offset] + .56*noise(rng, 468, 32)[rows, offset]
    grain += .19*noise(rng, SIZE)
    checks = unit(-1.4 - .82 * grain - .57*coarse)
    patina = .5 + .16*f_bm(rng, 6, .62, 7)
    height = .067*grain + .07*coarse - .34*checks - .095*rings - .18*knots
    value = .54 + .085*grain + .094*coarse - .31*checks - .095*rings - .43*knots
    pack(path, height, value, patina)
