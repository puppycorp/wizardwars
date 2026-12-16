"""Check actual EGL readback, including the two different LAN cameras."""
import numpy as np
from PIL import Image


def frame(name):
    with Image.open(f"target/{name}.png") as image:
        assert image.size == (1280, 720), name
        pixels = np.asarray(image.convert("RGB"), dtype=np.int16)
    assert pixels.std() > 25, name
    return pixels


def count_blue(region):
    return (region[:, :, 2] - region[:, :, 0] > 45).mean()


def count_flame(region):
    r, g, b = region.transpose(2, 0, 1)
    return ((r > 235) & (g > 151) & (b < 155)).sum()


play = frame("duel")
# Hero's cape in the foreground, clear aiming line, health and mana.
assert count_blue(play[450:618, 430:524]) > .52
assert (play[334:342, 618:676, 0] > 225).sum() > 70
assert play[37:45, 90:260, 0].mean() > 195
assert play[64:72, 90:260, 2].mean() > 205
# Switching gear changes the silhouette. An incoming fireball crosses the lane.
delta = np.abs(frame("blade") - play)
assert delta[285:505, 460:683].mean() > 1.1 and delta[160:290, 200:900].mean() < .5
assert count_flame(frame("incoming")[345:412, 603:691]) > 75
assert frame("map")[100:600, 350:930].std() > 19
assert count_blue(frame("survival")[361:448, 106:207]) > .13
assert np.abs(frame("sandbox")[639:, 330:978] - play[639:, 330:978]).mean() > 6
assert np.abs(frame("escape")[205:513] - play[205:513]).mean() > 9
r, g, b = frame("royale")[230:438].transpose(2, 0, 1)
assert ((r > 238) & (r - b > 140)).sum() > 3000
# Menu and match-over actions are visibly drawn, with distinct backdrops.
menu = frame("menu")
lost = frame("defeat")
assert menu[600:612, 107:272, 0].mean() > 215
assert (menu[45:108, 80:447, 0] > 205).sum() > 2400
assert lost[427:436, 530:751, 0].mean() > 210
assert (lost[260:322, 412:867, 0] > 205).sum() > 900
# Peers have different views of the same state and wear opposing colours.
host, guest = (frame(f"lan-{i}")[450:618, 430:524] for i in range(2))
assert count_blue(host) > .5 and (guest[:, :, 0] - guest[:, :, 2] > 37).mean() > .4
# The campaign ice barrier and the active blue lane tower.
for name, y, x, threshold in (("campaign", 326, 510, 2700), ("nexus", 270, 568, 500)):
    r, g, b = frame(name)[y:y+90, x:x+260].transpose(2, 0, 1)
    assert ((b - r > 65) & (g > 120)).sum() > threshold, name
print("Fourteen native OpenGL frame checks passed.")
