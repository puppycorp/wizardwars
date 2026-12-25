"""Periodic 3D flow and fuel for the fire shader. No animation frames on disk."""
import numpy as np


def bake_flow(path):
    rng = np.random.default_rng(11603)
    n = 64
    axis = np.fft.fftfreq(n, 1 / n)
    k = np.stack(np.meshgrid(axis, axis, axis, indexing="ij")[::-1])
    k2 = (k * k).sum(axis=0)

    def field():
        return np.fft.fftn(rng.standard_normal((n, n, n)))

    # Project out the component parallel to each wave vector. The resulting
    # displacement curls around pockets of fuel without crushing them flat.
    velocity = np.stack([field() for _ in range(3)])
    velocity -= k * (k * velocity).sum(axis=0) / np.maximum(k2, 1)
    velocity *= k2 * (k2 + 5) ** -2.05 * np.exp(-k2 / 220)
    fuel = field() * k2 * (k2 + 15) ** -1.90
    channels = [np.fft.ifftn(f).real for f in (*velocity, fuel)]
    data = np.stack([c / c.std() for c in channels], axis=-1)
    data = np.clip(np.rint(127.5 + 46 * data), 0, 255).astype(np.uint8)

    # 8x8 slices, with a wrap texel on all four sides. Hardware filters x/y
    # across the seam. The shader interpolates only the two adjacent z slices.
    tiles = np.pad(data, ((0, 0), (1, 1), (1, 1), (0, 0)), mode="wrap")
    tiles.reshape(8, 8, 66, 66, 4).transpose(0, 2, 1, 3, 4).tofile(path)
