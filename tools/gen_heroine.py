#!/usr/bin/env python3
"""Procedural heroine sprite generator (no external art, no AI services).

Draws a side-view heroine from a small parametric skeleton, shades her with
ordered (Bayer) dithering in a 1-bit look with red accents, and writes
sprite strips for Godot plus preview images.

Usage: python3 tools/gen_heroine.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

# ---------------------------------------------------------------- settings
FW, FH = 96, 104          # frame size in pixels
GROUND = 99               # y of the ground line inside a frame
HIP_X = 50
S = 6                     # supersampling factor while drawing

WHITE = (242, 234, 216)
RED = (224, 24, 45)
BLACK = (0, 0, 0)

SKIN, JACKET, SUIT, BOOT, GLOVE, HAIR = 0.97, 0.47, 0.13, 0.36, 0.30, 0.38
FAR = 0.55                # tone multiplier for the far-side limbs
HILITE = 0.20

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6],
                  [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "heroine")


# ---------------------------------------------------------------- drawing
class Canvas:
    """Supersampled canvas. R = luminance, G = red flag, A = coverage."""

    def __init__(self):
        self.im = Image.new("RGBA", (FW * S, FH * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    @staticmethod
    def _col(tone, red=False):
        return (int(max(0, min(1, tone)) * 255), 255 if red else 0, 0, 255)

    def circle(self, p, r, tone, red=False):
        x, y = p
        self.d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S],
                       fill=self._col(tone, red))

    def poly(self, pts, tone, red=False):
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=self._col(tone, red))

    def _capsule(self, p1, r1, p2, r2, tone, red):
        dx, dy = p2[0] - p1[0], p2[1] - p1[1]
        ln = math.hypot(dx, dy) or 1e-6
        nx, ny = -dy / ln, dx / ln
        self.poly([(p1[0] + nx * r1, p1[1] + ny * r1), (p2[0] + nx * r2, p2[1] + ny * r2),
                   (p2[0] - nx * r2, p2[1] - ny * r2), (p1[0] - nx * r1, p1[1] - ny * r1)],
                  tone, red)
        self.circle(p1, r1, tone, red)
        self.circle(p2, r2, tone, red)

    def limb(self, p1, r1, p2, r2, tone, red=False, outline=1.0, hilite=True):
        """Tapered limb: black separation outline, fill, light-side highlight."""
        if outline:
            self._capsule(p1, r1 + outline, p2, r2 + outline, 0.0, False)
        self._capsule(p1, r1, p2, r2, tone, red)
        if hilite:
            o1, o2 = r1 * 0.4, r2 * 0.4
            self._capsule((p1[0] + o1, p1[1] - o1), r1 * 0.3,
                          (p2[0] + o2, p2[1] - o2), r2 * 0.3, tone + HILITE, red)

    def chain(self, pts, r0, r1, tone, red=False, outline=0.6):
        n = len(pts) - 1
        rad = [r0 + (r1 - r0) * i / n for i in range(n + 1)]
        if outline:
            for i in range(n):
                self._capsule(pts[i], rad[i] + outline, pts[i + 1], rad[i + 1] + outline, 0.0, False)
        for i in range(n):
            self._capsule(pts[i], rad[i], pts[i + 1], rad[i + 1], tone, red)
        for i in range(n):  # streak highlight
            self._capsule((pts[i][0], pts[i][1] - rad[i] * 0.4), rad[i] * 0.3,
                          (pts[i + 1][0], pts[i + 1][1] - rad[i + 1] * 0.4), rad[i + 1] * 0.3,
                          tone + HILITE, red)

    def render(self):
        """Downsample, dither to the 3-colour palette, add rim light."""
        small = np.asarray(self.im.resize((FW, FH), Image.BOX)).astype(float) / 255.0
        alpha = small[..., 3]
        inside = alpha > 0.5
        lum = np.where(alpha > 0, small[..., 0] / np.maximum(alpha, 1e-6), 0)
        red = (small[..., 1] / np.maximum(alpha, 1e-6) > 0.5) & inside
        thr = np.tile(BAYER, (FH // 4 + 1, FW // 4 + 1))[:FH, :FW]
        lit = (lum > thr) & inside

        # rim light: silhouette edge facing up / front (light from upper right)
        pad = np.pad(inside, 1)
        rim = inside & (~pad[:-2, 1:-1] | ~pad[1:-1, 2:])
        # faint back edge so the dark suit still reads against black
        back = inside & (~pad[1:-1, :-2] | ~pad[2:, 1:-1]) & ~rim
        yy, xx = np.mgrid[0:FH, 0:FW]
        back &= (xx + yy) % 2 == 0

        out = np.zeros((FH, FW, 4), np.uint8)
        out[inside] = (*BLACK, 255)
        out[(lit | rim | back) & ~red] = (*WHITE, 255)
        out[red & (lit | rim)] = (*RED, 255)
        return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------- skeleton
def polar(p, ang_deg, ln):
    """Point at distance ln from p; angle 0 = straight down, + = forward (right)."""
    a = math.radians(ang_deg)
    return (p[0] + math.sin(a) * ln, p[1] + math.cos(a) * ln)


def torso_point(hip, lean, x, y):
    """Torso-local (x forward, y up from hip) -> frame coordinates."""
    a = math.radians(lean)
    return (hip[0] + x * math.cos(a) + y * math.sin(a),
            hip[1] + x * math.sin(a) - y * math.cos(a))


TORSO = [(4.6, -2), (4.4, 2), (2.9, 8), (3.6, 12), (8.2, 15.5), (7.0, 19.8), (3.2, 23.5), (2.0, 26.5),
         (-1.6, 26.5), (-4.0, 23), (-4.2, 17), (-2.4, 9), (-5.6, 4), (-7.4, 0), (-6.0, -3)]
JACKET_POLY = [(4.2, 12.6), (8.5, 15.5), (7.3, 20.0), (3.4, 23.8), (2.0, 26.5), (-1.6, 26.5),
               (-4.3, 23), (-4.5, 17), (-3.6, 12.6)]


def smooth(pts, rounds=2):
    for _ in range(rounds):
        new = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            new.append((a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25))
            new.append((a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75))
        pts = new
    return pts


def leg_points(hip, thigh_a, knee_bend):
    knee = polar(hip, thigh_a, 20)
    ankle = polar(knee, thigh_a - knee_bend, 20)
    return knee, ankle


def draw_leg(c, hip, knee, ankle, shin_a, flat, mul):
    c.limb(hip, 5.3, knee, 3.7, SUIT * mul)
    c.limb(knee, 3.7, ankle, 2.4, SUIT * mul)
    # boot: shaft over the lower shin + foot
    mid = (knee[0] + (ankle[0] - knee[0]) * .5, knee[1] + (ankle[1] - knee[1]) * .5)
    toe = (ankle[0] + 6.5, ankle[1] + 1.0) if flat else polar(ankle, shin_a + 78, 6.5)
    c.limb(ankle, 2.6, toe, 1.9, BOOT * mul)
    c.limb(mid, 3.5, ankle, 2.9, BOOT * mul)


def draw_arm(c, shoulder, upper_a, elbow_bend, mul):
    elbow = polar(shoulder, upper_a, 11.5)
    hand = polar(elbow, upper_a + elbow_bend, 10.5)
    c.limb(shoulder, 2.9, elbow, 2.3, JACKET * mul)
    c.limb(elbow, 2.2, hand, 1.8, SUIT * mul + 0.08)
    c.circle(hand, 2.6, 0.0)
    c.circle(hand, 2.0, GLOVE * mul + 0.2)


def streamer(base, n, step, wind, t, amp, phase, sag=0.05):
    """Chain of points trailing behind (wind=1) or hanging down (wind=0)."""
    pts = [base]
    for i in range(1, n + 1):
        wave = math.sin(i * 0.75 - t * 2 * math.pi + phase) * amp * i / n
        x = base[0] - i * step * wind
        y = base[1] + i * step * (1 - wind) + i * i * sag * wind
        if wind > 0.5:
            y += wave
        else:
            x += wave
        pts.append((x, y))
    return pts


def draw_pose(pose):
    """pose: dict of joint angles etc. Returns one rendered RGBA frame."""
    c = Canvas()
    t = pose.get("t", 0.0)
    lean = pose["lean"]
    wind = pose["wind"]
    hip = (HIP_X, 0.0)

    legs = []
    for thigh, knee_bend in (pose["near_leg"], pose["far_leg"]):
        knee, ankle = leg_points(hip, thigh, knee_bend)
        legs.append((knee, ankle, thigh - knee_bend))

    # put the lowest foot on the ground (or lift the body when airborne)
    lowest = max(l[1][1] for l in legs) + 3.0
    dy = GROUND - lowest - pose.get("air", 0.0)
    hip = (hip[0], hip[1] + dy)
    legs = [((k[0], k[1] + dy), (a[0], a[1] + dy), sa) for k, a, sa in legs]
    grounded = pose.get("air", 0.0) == 0
    flat = [grounded and abs(l[1][1] + 3.0 - GROUND) < 1.2 for l in legs]

    shoulder = torso_point(hip, lean, 0.3, 22.5)
    neck = torso_point(hip, lean, 0.4, 26)
    head = torso_point(hip, lean * 0.6, 1.4, 32.5)

    # ---- far side
    draw_arm(c, (shoulder[0] + 1.0, shoulder[1]), *pose["far_arm"], FAR)
    draw_leg(c, hip, *legs[1], flat[1], FAR)

    # ---- scarf tails + ponytail (behind the body)
    sbase = (neck[0] - 2.5, neck[1] + 0.5)
    c.chain(streamer(sbase, 9, 2.7, wind, t, 3.2, 0.0), 2.6, 1.0, 0.9, red=True)
    c.chain(streamer((sbase[0], sbase[1] + 1.5), 7, 2.5, wind, t, 2.6, 1.9, sag=0.11),
            2.3, 0.9, 0.55, red=True)
    pbase = (head[0] - 4.6, head[1] - 2.6)
    c.chain(streamer(pbase, 9, 2.6, max(wind, 0.12), t, 2.4, 0.9, sag=0.03), 2.7, 0.7, HAIR)

    # ---- torso
    body = smooth([torso_point(hip, lean, x, y) for x, y in TORSO])
    grow = [torso_point(hip, lean, x * 1.14, y * 1.03) for x, y in TORSO]
    c.poly(smooth(grow), 0.0)
    c.poly(body, SUIT)
    c.poly(smooth([torso_point(hip, lean, x, y) for x, y in JACKET_POLY]), JACKET)
    c.poly(smooth([torso_point(hip, lean, x, y) for x, y in
                   [(5.0, 14.2), (7.6, 15.6), (6.6, 19), (4.6, 21)]]), JACKET + HILITE)
    # belt with red buckle
    c.limb(torso_point(hip, lean, -4.6, 3.6), 1.0, torso_point(hip, lean, 3.9, 3.6), 1.0,
           BOOT, outline=0.4, hilite=False)
    c.circle(torso_point(hip, lean, 3.6, 3.6), 1.3, 1.0, red=True)

    # ---- near leg + thigh holster
    knee, ankle, shin_a = legs[0]
    draw_leg(c, hip, knee, ankle, shin_a, flat[0], 1.0)
    h1 = (hip[0] + (knee[0] - hip[0]) * .35, hip[1] + (knee[1] - hip[1]) * .35)
    h2 = (hip[0] + (knee[0] - hip[0]) * .7, hip[1] + (knee[1] - hip[1]) * .7)
    c.limb(h1, 2.6, h2, 2.2, BOOT + 0.15, outline=0.5, hilite=False)

    # ---- neck, head, hair, visor
    c.limb(neck, 1.9, (head[0] - 0.3, head[1] + 3), 1.9, SKIN * 0.8, hilite=False)
    c.circle(head, 6.4, 0.0)
    c.circle(head, 5.7, HAIR)
    c.circle((head[0] - 1.2, head[1] - 2.4), 2.6, HAIR + HILITE)
    face = [(-0.8, -1.8), (4.4, -2.2), (5.2, 0.4), (6.3, 1.5), (5.0, 2.2), (5.1, 3.6),
            (4.2, 5.6), (1.2, 6.2), (-0.6, 3.6)]
    c.poly(smooth([(head[0] + x, head[1] + y) for x, y in face], 1), SKIN)
    c.poly([(head[0] + x, head[1] + y) for x, y in
            [(0.4, -2.0), (6.2, -2.0), (6.4, 0.6), (0.4, 0.6)]], 1.0, red=True)
    c.circle((head[0] + 4.7, head[1] + 3.6), 0.6, 1.0, red=True)          # lips
    c.circle(pbase, 2.0, 1.0, red=True)                                   # hair tie
    # scarf wrapped around the neck
    c.limb((neck[0] - 2.6, neck[1] - 0.2), 2.3, (neck[0] + 2.8, neck[1] + 1.4), 2.5,
           0.9, red=True, outline=0.6)

    # ---- near arm
    draw_arm(c, shoulder, *pose["near_arm"], 1.0)
    return c.render()


# ---------------------------------------------------------------- animations
def run_pose(t):
    def leg(tt):
        s, co = math.sin(2 * math.pi * tt), math.cos(2 * math.pi * tt)
        return (48 * s + 6, 12 + 88 * max(0.0, co) ** 1.2)

    def arm(tt):
        s = math.sin(2 * math.pi * tt)
        return (-42 * s, 78 + 22 * s)

    air = 2.5 * abs(math.sin(2 * math.pi * t)) ** 2
    return dict(t=t, lean=13, wind=1.0, air=air,
                near_leg=leg(t), far_leg=leg(t + .5),
                near_arm=arm(t), far_arm=arm(t + .5))


def idle_pose(t):
    b = math.sin(2 * math.pi * t)
    return dict(t=t, lean=1.5 + b * 0.8, wind=0.0,
                near_leg=(13, 8 + b * 2), far_leg=(-11, 2 + b * 2),
                near_arm=(-6 + b, 28), far_arm=(10 - b, 14))


def jump_pose(rising):
    if rising:
        return dict(t=0.1, lean=8, wind=0.75, air=9,
                    near_leg=(62, 100), far_leg=(-18, 28),
                    near_arm=(-60, 95), far_arm=(50, 70))
    return dict(t=0.6, lean=2, wind=0.25, air=5,
                near_leg=(28, 34), far_leg=(-14, 46),
                near_arm=(-70, 60), far_arm=(55, 50))


ANIMS = {
    "idle": [idle_pose(i / 4) for i in range(4)],
    "run": [run_pose(i / 8) for i in range(8)],
    "jump": [jump_pose(True), jump_pose(False)],
}


def strip(frames):
    im = Image.new("RGBA", (FW * len(frames), FH), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        im.paste(f, (i * FW, 0))
    return im


def on_black(im, scale):
    bg = Image.new("RGBA", im.size, (*BLACK, 255))
    bg.alpha_composite(im)
    return bg.convert("RGB").resize((im.width * scale, im.height * scale), Image.NEAREST)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    rendered = {name: [draw_pose(p) for p in poses] for name, poses in ANIMS.items()}
    for name, frames in rendered.items():
        strip(frames).save(os.path.join(OUT_DIR, f"heroine_{name}.png"))

    # preview sheet (all animations on black, 4x)
    rows = [strip(f) for f in rendered.values()]
    sheet = Image.new("RGBA", (max(r.width for r in rows), FH * len(rows)), (0, 0, 0, 0))
    for i, r in enumerate(rows):
        sheet.paste(r, (0, i * FH))
    on_black(sheet, 4).save(os.path.join(OUT_DIR, "preview_sheet.png"))

    gif = [on_black(f, 5) for f in rendered["run"]]
    gif[0].save(os.path.join(OUT_DIR, "preview_run.gif"), save_all=True,
                append_images=gif[1:], duration=85, loop=0)
    print("wrote", sorted(os.listdir(OUT_DIR)))


if __name__ == "__main__":
    main()
