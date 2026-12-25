"""Check actual EGL readback, including the two different LAN cameras."""
import numpy as np
from PIL import Image


def frame(name, min_std=25):
    with Image.open(f"target/{name}.png") as image:
        assert image.size == (1280, 720), name
        pixels = np.asarray(image.convert("RGB"), dtype=np.int16)
    assert pixels.std() > min_std, name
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
# The pale segment covers just the mana spent returning a charged Firebolt.
# It fades while the remaining mana stays blue and the HP bar stays full.
hit, rest = frame("shield-hit"), frame("shield-rest")
for view in (hit, rest):
    assert view[37:45, 90:260, 0].mean() > 195
    assert view[64:72, 100:184, 2].mean() > 205
    assert view[64:72, 256:262, 2].mean() < 100
assert hit[64:72, 210:242, 0].mean() > 175
assert rest[64:72, 210:242, 2].mean() < 100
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
# Three live menu clients filled a partial room and started a match. Check
# the shared form, early start prompt, player list and in-match seat badge.
for name in ("room-host", "room-join", "room-wait"):
    screen = frame(name)
    assert (screen[136:204, 418:859, 0] > 220).sum() > 900, name
    assert screen[493:522, 444:834, 0].mean() > 211, name
assert (frame("room-board")[170:409, 274:974, 0] > 210).sum() > 2700
badge = frame("room-play")[161:189, 1120:1257]
assert badge[:, :, 0].mean() < 80 and (badge[:, :, 2] > 185).sum() > 32
# The campaign ice barrier and the active blue lane tower.
for name, y, x, threshold in (("campaign", 326, 510, 2700), ("nexus", 270, 568, 500)):
    r, g, b = frame(name)[y:y+90, x:x+260].transpose(2, 0, 1)
    assert ((b - r > 65) & (g > 120)).sum() > threshold, name
# A raised pair of burning fists, then the shock front at ground level.
raised, wave, spires = (frame(f"boss-{n}") for n in (123, 183, 717))
for view in (raised, wave, spires):
    assert (view[45:54, 490:790, 0] > 180).mean() > .85, "Missing team boss bar"
assert count_flame(raised[100:230, 413:835]) > 1200
assert count_flame(wave[410:578, 180:1130]) > 6500
assert count_flame(spires[536:632, 185:950]) > 4200, "Missing eruption warning"
# The orb grows on the staff. Fire and the lasting, darker excavation
# occupy the same part of the screen before and after the flash clears.
charge, full = frame("charge"), frame("full")
assert count_flame(full[245:395, 520:665]) > 1.5 * count_flame(charge[245:395, 520:665])
assert count_flame(frame("blast")[300:490, 340:790]) > 9000
r, g, b = frame("crater")[300:490, 340:790].transpose(2, 0, 1)
assert ((r < 73) & (g < 50) & (b < 70)).sum() > 9000
# A vertical cutout disappears from above. A volume should fill the
# footprint, while the near stone hides the base but leaves the tips alone.
timber, cover, above = (frame(f"fire-{view}") for view in ("timber", "cover", "above"))
base = np.s_[403:482, 560:720]
tips = np.s_[225:347, 560:720]
assert count_flame(timber[base]) > 1200 and count_flame(cover[base]) < 50, "Fire through cover"
assert count_flame(timber[tips]) > 300 and np.abs(timber[tips] - cover[tips]).mean() < 2, "Clipped flame tips"
r, g, b = above[200:500, 476:817].transpose(2, 0, 1)
assert ((r > 195) & (r > g + 37) & (r > b + 122)).sum() > 8500, "Flat overhead fire"
# Front and full guards both light up. Only the dome reaches behind the wizard.
def shield_pixels(name):
    r, g, b = frame(name)[370:617, 340:690].transpose(2, 0, 1)
    return ((r < 138) & (g > 120) & (b > 175) & (b > r + 86)).sum()


guard = shield_pixels("guard")
assert guard > 1400 and shield_pixels("sphere") > guard * 1.4
water, ice = frame("water"), frame("ice")
assert count_blue(water[308:440, 450:699]) > .6
assert np.abs(ice - water)[310:380, 560:692].mean() > 20
assert np.array_equal(frame("restored"), ice), "Postprocessing changed after a resize"
# The hook paints a broader warning than the slam at the same distance.
slam = count_flame(frame("slam")[490:632, 300:825])
sweep = count_flame(frame("sweep")[490:632, 300:825])
assert slam > 5000 and sweep > 1.25 * slam
assert count_flame(frame("uphill")[599:629, 430:611]) > 1200, "Slam warning buried in crater"
r, g, b = frame("slash")[350:480, 580:738].transpose(2, 0, 1)
assert ((r < 190) & (g > 210) & (b > 225)).sum() > 180, "Missing katana trail"


def edge_pixels(image):
    r, g, b = image.transpose(2, 0, 1)
    return ((r < 171) & (g > 203) & (b > 220)).sum()


ready, cut, low, rise, overhead = (frame(name) for name in ("ready", "cut", "low", "rise", "overhead"))
assert edge_pixels(cut[166:492, :540]) > 2200, "Falling cut missing its arc"
assert edge_pixels(low) < edge_pixels(ready) * .55, "Trail did not fade at low guard"
assert edge_pixels(rise[504:625]) > 2750, "Return cut must start low"
assert edge_pixels(overhead[:180, 567:762]) > 180, "Two-handed windup above the hat"
boots = np.s_[474:641, 454:813]
assert all(np.abs(f[boots] - ready[boots]).mean() > 6 for f in (cut, low, rise, overhead)), "Rigid lower body"
r, g, b = frame("greatsword")[275:614, :572].transpose(2, 0, 1)
assert ((r > 245) & (g > 133) & (r - b > 150)).sum() > 1750, "Missing flame sweep"

# A guided stroke should stay on the same side of the target as its tip,
# whether viewed from the shoulder or in first person. The returning blade
# must be visible to the left of the orc even with the wizard in frame.
assert edge_pixels(frame("mouse-shoulder")[340:490, 670:905]) > 460, "Hidden shoulder-view stroke"
assert edge_pixels(frame("mouse-cut")[400:585, 745:980]) > 900, "Hidden first-person stroke"
assert edge_pixels(frame("mouse-backhand")[265:412, 430:590]) > 185, "Hidden backhand"
r, g, b = frame("mouse-section")[320:410, 811:920].transpose(2, 0, 1)
assert ((r > 60) & (r > g * 3) & (r > b * 2)).sum() > 145, "Missing cap on the second loose section"


def violet(image):
    r, g, b = image.transpose(2, 0, 1)
    return ((b > 205) & (r > 117) & (b > g + 37) & (r > g + 15)).sum()


def crimson(image):
    r, g, b = image[:, 415:852].transpose(2, 0, 1)
    return (r - g > 42) & (r - b > 12) & (b - g > 8)


assert violet(frame("wand")[225:369, 500:609]) > 20, "Missing wand crystal"
assert violet(frame("wand-bolt")[200:390, :434]) > 2500, "Missing stun bolt"
flight = crimson(frame("wand-flight"))
down = crimson(frame("wand-down"))
up = crimson(frame("wand-up"))
assert flight[:420].sum() > 9000 and flight[420:].sum() < 600, "Robe did not leave the ground"
assert down[:420].sum() < 600 and down[420:].sum() > 8000, "Ragdoll did not land flat"
assert up[:420].sum() > 1500 and up[420:].sum() > 5000, "Wizard did not get back up"
r, g, b = frame("wand-orc")[120:364, 365:560].transpose(2, 0, 1)
assert ((g > r + 6) & (g > b + 6) & (g > 33)).sum() > 5000, "Missing airborne orc legs"
dungeon = frame("dungeon")
assert dungeon[20:140, 350:930].mean() < play[20:140, 350:930].mean() * 0.5, "Dungeon ceiling should be dark"
assert dungeon[37:45, 90:260, 0].mean() > 195 and dungeon[64:72, 90:260, 2].mean() > 205
assert frame("dungeon-map", 18)[150:570, 440:840].std() > 24
fps, fps_blade = frame("fps"), frame("fps-blade")
assert fps[20:140, 350:930].mean() < play[20:140, 350:930].mean() * 0.5
assert fps_blade[20:140, 350:930].mean() < play[20:140, 350:930].mean() * 0.5
assert np.abs(fps - dungeon).mean() > 15
assert np.abs(fps_blade[320:, 500:] - fps[320:, 500:]).mean() > 5
vr = frame("vr-sbs")
left, right = vr[:, :640], vr[:, 640:]
assert left.std() > 20 and right.std() > 20
assert left[20:140, 160:480].mean() < play[20:140, 350:930].mean() * 0.5
assert right[20:140, 160:480].mean() < play[20:140, 350:930].mean() * 0.5
assert 3.0 < np.abs(left - right).mean() < 90.0
vr_hands = frame("vr-hands")
hl, hr = vr_hands[:, :640], vr_hands[:, 640:]
assert hl.std() > 20 and hr.std() > 20
assert hl[20:140, 160:480].mean() < play[20:140, 350:930].mean() * 0.5
assert hr[20:140, 160:480].mean() < play[20:140, 350:930].mean() * 0.5
assert 3.0 < np.abs(hl - hr).mean() < 90.0
assert np.abs(vr_hands - vr).mean() > 4.0
vr_pull = frame("vr-pull")
pl, pr = vr_pull[:, :640], vr_pull[:, 640:]
assert pl.std() > 20 and pr.std() > 20
assert 3.0 < np.abs(pl - pr).mean() < 90.0
assert ((vr_pull[:, :, 2] > 200) & (vr_pull[:, :, 1] > 180)).sum() > 200
vr_holsters = frame("vr-holsters")
hhl, hhr = vr_holsters[:, :640], vr_holsters[:, 640:]
assert hhl.std() > 20 and hhr.std() > 20
assert 3.0 < np.abs(hhl - hhr).mean() < 90.0
vr_crossbow = frame("vr-crossbow")
cl, cr = vr_crossbow[:, :640], vr_crossbow[:, 640:]
assert cl.std() > 20 and cr.std() > 20
assert 3.0 < np.abs(cl - cr).mean() < 90.0
assert ((vr_crossbow[:, :, 0] > 180) & (vr_crossbow[:, :, 1] > 130)).sum() > 200
vr_sword = frame("vr-sword")
sl, sr = vr_sword[:, :640], vr_sword[:, 640:]
assert sl.std() > 20 and sr.std() > 20
assert 3.0 < np.abs(sl - sr).mean() < 90.0
assert ((vr_sword[:, :, 2] > 170) & (vr_sword[:, :, 1] > 150)).sum() > 200
vr_dis = frame("vr-dismember")
dl, dr = vr_dis[:, :640], vr_dis[:, 640:]
assert dl.std() > 20 and dr.std() > 20
assert 3.0 < np.abs(dl - dr).mean() < 90.0
# Inspect the shaded cross section under the brass bracer in each eye.
# A red health bar or a spray elsewhere in the image cannot pass this.
for eye in (dl, dr):
    r, g, b = eye[376:419, 270:420].transpose(2, 0, 1)
    assert ((r > 70) & (r > g * 3) & (r > b * 2)).sum() > 330, "Missing forearm cap"
vr_wand = frame("vr-wand")
wl, wr = vr_wand[:, :640], vr_wand[:, 640:]
assert wl.std() > 20 and wr.std() > 20
assert 3.0 < np.abs(wl - wr).mean() < 90.0
for eye in (wl, wr):
    r, g, b = eye.transpose(2, 0, 1)
    assert ((b > 200) & (g > 170) & (b > r + 20)).sum() > 20, "Missing VR wand bolt"
# The two captures share the lifted arm, lighting, particles and camera.
# Only the near face of the struck bracer may gain a bright lip and groove.
nick, clean = frame("nick"), frame("bracer")
change = nick.sum(axis=2) - clean.sum(axis=2)
inside = change[255:496, 566:742]
assert (inside > 150).sum() > 450 and (inside < -90).sum() > 500, "Missing metal nick"
assert (np.abs(change) > 90).sum() == (np.abs(inside) > 90).sum(), "Mark left the moving bracer"
r_src = frame("replay-src")
r_play = frame("replay-play")
r_god = frame("replay-god")
r_over = frame("replay-overhead")
for name, img in (("replay-src", r_src), ("replay-play", r_play), ("replay-god", r_god), ("replay-overhead", r_over)):
    assert img.std() > 20, f"Blank replay frame {name}"
assert np.abs(r_god - r_play).mean() > 15, "God-view replay camera matches player view"
assert np.abs(r_over - r_play).mean() > 15, "Overhead replay camera matches player view"
assert np.abs(r_god[652:708, 160:1120] - r_src[652:708, 160:1120]).mean() > 12, "Missing replay HUD bar in God view"
assert np.abs(r_over[652:708, 160:1120] - r_src[652:708, 160:1120]).mean() > 12, "Missing replay HUD bar in overhead view"
for name in ("ctf-vault", "ctf-courtyard", "ministry-ctf"):
    ctf = frame(name)
    assert ctf[14:76, 492:788].std() > 12, f"Missing CTF scoreboard in {name}"
    assert ctf[76:95, 492:788].std() > 10, f"Missing CTF flag status bar in {name}"
min_duel = frame("ministry-duel")
min_map = frame("ministry-map")
assert min_map[100:600, 320:960].std() > 19, "Missing Ministry map overview"
assert (min_duel[:, :, 1] > min_duel[:, :, 0] + 10).mean() > 0.04, "Ministry scene missing emerald lighting"
print("Native OpenGL frame checks passed, including Boss Hunt, Dungeon, CTF, The Ministry, FPS, VR hands, pull, holsters, crossbow, sword, dismemberment and replays.")
