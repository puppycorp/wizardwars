"""Bake the distant terrain as an angular height-field render, in linear time.

Columns point outwards from the arena. Each height field wraps in azimuth.
Silhouettes, lighting, snow and valley mist are baked, sky and weather stay
live in the shader. No asset downloads or GPU dependency at build time.
"""
import numpy as np
from PIL import Image

WIDTH, HEIGHT = 6144, 512
SCALE = WIDTH / (2 * np.pi)
SUN = (-0.56, 0.36, -1.0)


def field(rng, size, cols, rows):
    """Bicubic value noise with a two-texel periodic border."""
    grid = rng.standard_normal((rows, cols), dtype=np.float32)
    padded = Image.fromarray(np.pad(grid, 2, mode="wrap"))
    return np.asarray(padded.resize(size, Image.Resampling.BICUBIC, box=(2, 2, cols+2, rows+2)))


def unit(x):
    return np.clip(x, 0, 1)


def rasterize(image, hills, tint):
    # A progressively farther row is visible only above the horizon so far.
    # Record the first visible sample for each interval, then fill vertically.
    lines = np.clip((hills + .06)*SCALE + .5, 0, HEIGHT).astype(np.int16)
    np.maximum.accumulate(lines, axis=0, out=lines)
    spans = np.zeros((HEIGHT, WIDTH), dtype=np.int16)
    row, col = np.nonzero(np.diff(lines, axis=0))
    spans[lines[row, col], col] = row + 1
    np.maximum.accumulate(spans, axis=0, out=spans)
    y, x = np.nonzero(np.arange(HEIGHT)[:, None] < lines[-1])
    image[y, x, :3] = (255 * unit(tint[spans[y, x], x])).astype(np.uint8)
    image[y, x, 3] = 255


def bake_horizon(path):
    rng = np.random.default_rng(8145)
    image = np.zeros((HEIGHT, WIDTH, 4), dtype=np.uint8)
    angle = np.arange(WIDTH, dtype=np.float32) / SCALE
    sx, sy, sz = np.array(SUN) / np.linalg.norm(SUN)
    across = (sx*np.cos(angle) + sz*np.sin(angle)).astype(np.float32)
    away = (sx*np.sin(angle) - sz*np.cos(angle)).astype(np.float32)
    scatter = unit(.5 + .5*away)**6
    # In order from the snowy watershed down to the near treeline.
    for layer, (peak, amplitude, snowline) in enumerate((
        (.263, .094, .216), (.169, .063, .224), (.087, .035, .29)
    )):
        rows = 448 if not layer else 288
        size = (WIDTH, rows)
        z = np.arange(rows, dtype=np.float32)[:, None]
        ridge = z / rows - .75
        # The long descending shoulders of each range are broken by spurs,
        # then much smaller rills. Warp the creases to follow the mountains.
        profile = field(rng, (WIDTH, 1), 31 + 9*layer, 1)
        shape = field(rng, size, 42, 4)
        warp = field(rng, size, 88, 8) * 21 + shape * 36
        crags = .61*profile + .39*shape
        x = np.arange(WIDTH)
        for k in range(7):
            frequency = 1 << k
            folds = field(rng, size, 76*frequency, 4*frequency)
            offset = np.rint(warp * (.8/frequency + .2)).astype(np.int32)
            folds = folds[z.astype(int), (x + offset) % WIDTH]
            crags += (.68 - abs(folds)) * (.56 * .515**k)
            warp += folds * (11 / frequency)
        falloff = (.67 + .16*shape) * np.abs(ridge)**1.17
        hills = (peak + amplitude * crags - falloff).astype(np.float32)
        # Heights are elevation tangents. Convert to local slopes on the
        # radial grid before evaluating direct light and snow retention.
        du = (np.roll(hills, -1, 1) - np.roll(hills, 1, 1)) * (.5*SCALE)
        dv = np.gradient(hills, axis=0) * (rows * 1.22) + hills
        up = 1 / np.sqrt(1 + du*du + dv*dv)
        direct = unit((sy - du * across - dv * away) * up)
        occlusion = np.zeros_like(hills)
        for distance in (5, 21, 68, 153):
            dx = np.rint(across * distance).astype(int)
            dz = np.rint(away * distance * (rows*1.22/SCALE)).astype(int)
            neighbour = hills[np.clip(z.astype(int)+dz, 0, rows-1), (x + dx) % WIDTH]
            slope = (neighbour-hills) * (SCALE/distance) + away * hills
            occlusion = np.maximum(occlusion, unit(4*(slope - sy)))
        direct *= (1 - .93*occlusion)
        fleck = field(rng, size, WIDTH, rows)
        snow = unit(.5 + (hills-snowline)*21 + 4*(up-.74) + .18*fleck)
        stone = [.25, .237, .222] if layer < 2 else [.118, .177, .145]
        albedo = np.array(stone, np.float32) + snow[:, :, None] * np.array([.59, .62, .685], np.float32)
        ambient = (.33 + .36*up + .048*fleck)[:, :, None] * np.array([.75, .86, 1.03], np.float32)
        lit = albedo * (ambient + direct[:, :, None] * np.array([1.37, 1.1, .77], np.float32))
        # Colder mountain shadows, warm forward scattering through the low passes.
        mist = (.42 - .109*layer + .34*unit((peak - hills)*5) + .162*scatter)
        haze = np.array([.65, .755, .857], np.float32) + scatter[:, None] * np.array([.37, .136, -.045], np.float32)
        color = lit + (haze - lit)*mist[:, :, None]
        if layer == 2:
            # At several kilometres each spruce subtends a handful of pixels.
            trees = np.maximum(0, .003 + .002*field(rng, size, WIDTH // 2, rows))
            hills += trees * unit(2*up - .6)
        rasterize(image, hills, color)
    image.tofile(path)
