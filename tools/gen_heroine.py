#!/usr/bin/env python3
"""Procedural heroine sprite generator (no external art, no AI services).

An original adventurer heroine is drawn from a parametric side-view body:
shaped limbs, IK-planted feet, keyframed gait curves and a small verlet
simulation for ponytail and scarf.  Everything is shaded with ordered
(Bayer) dithering in a black / off-white look with red accents.

Usage: python3 tools/gen_heroine.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

# ---------------------------------------------------------------- settings
FW, FH = 144, 144         # frame size
GROUND = 137              # y of the ground line inside a frame
HIP_X = 86
S = 4                     # supersampling while drawing

WHITE, RED, BLACK = (242, 234, 216), (224, 24, 45), (0, 0, 0)

SKIN, TOP, SHORTS, BELT, BOOT, GLOVE, HAIR, STRAP = 0.93, 0.20, 0.36, 0.62, 0.30, 0.38, 0.27, 0.12
FAR = 0.5                 # tone multiplier for far-side limbs
RAMP = [0.45, 0.80, 1.05, 1.15, 1.00]   # shading across a limb, back -> front

THIGH, SHIN, ANKLE_H = 27.0, 27.0, 5.0
SPINE, NECK = 33.0, 9.5
UPPER, FORE = 16.0, 15.0

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6],
                  [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "heroine")


# ---------------------------------------------------------------- helpers
def hermite(keys, t, periodic=True):
    """Smooth interpolation through (time, value) keys without overshoot."""
    keys = sorted(keys)
    if periodic:
        t = t % 1.0
        keys = [(keys[-1][0] - 1, keys[-1][1])] + keys + [(keys[0][0] + 1, keys[0][1]),
                                                           (keys[1][0] + 1, keys[1][1])]
        keys = [(keys[-4][0] - 1, keys[-4][1])] + keys
    else:
        t = min(max(t, keys[0][0]), keys[-1][0])
        keys = [keys[0]] + keys + [keys[-1]]
    ts = [k[0] for k in keys]
    vs = [k[1] for k in keys]

    def slope(i):
        a, b = vs[i] - vs[i - 1], vs[i + 1] - vs[i]
        if a * b <= 0 or ts[i + 1] == ts[i - 1]:
            return 0.0
        return (vs[i + 1] - vs[i - 1]) / (ts[i + 1] - ts[i - 1])

    for i in range(1, len(keys) - 2):
        if ts[i] <= t <= ts[i + 1] and ts[i + 1] > ts[i]:
            h = ts[i + 1] - ts[i]
            u = (t - ts[i]) / h
            m0, m1 = slope(i) * h, slope(i + 1) * h
            return ((2 * u ** 3 - 3 * u ** 2 + 1) * vs[i] + (u ** 3 - 2 * u ** 2 + u) * m0 +
                    (-2 * u ** 3 + 3 * u ** 2) * vs[i + 1] + (u ** 3 - u ** 2) * m1)
    return vs[-2]


def profile(table, s):
    """Interpolate a (s, front, back) table at positions s."""
    t = np.array(table)
    return np.interp(s, t[:, 0], t[:, 1]), np.interp(s, t[:, 0], t[:, 2])


def down(ang):
    """Unit vector for an angle measured from straight down, + = forward."""
    a = math.radians(ang)
    return np.array([math.sin(a), math.cos(a)])


def frame_of(ang):
    """(forward, up) unit vectors of a part tilted forward by ang degrees."""
    a = math.radians(ang)
    return np.array([math.cos(a), math.sin(a)]), np.array([math.sin(a), -math.cos(a)])


# ---------------------------------------------------------------- canvas
class Canvas:
    """Supersampled canvas. R = luminance, G = red flag, A = coverage."""

    def __init__(self):
        self.im = Image.new("RGBA", (FW * S, FH * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    @staticmethod
    def _col(tone, red=False):
        return (int(max(0.0, min(1.0, tone)) * 255), 255 if red else 0, 0, 255)

    def poly(self, pts, tone, red=False, outline=0.0):
        p = [(float(x) * S, float(y) * S) for x, y in pts]
        if outline:
            self.d.polygon(p, fill=self._col(0))
            self.d.line(p + [p[0]], fill=self._col(0), width=int(round(outline * 2 * S)), joint="curve")
        self.d.polygon(p, fill=self._col(tone, red))

    def circle(self, p, r, tone, red=False, outline=0.0):
        x, y = float(p[0]), float(p[1])
        if outline:
            ro = r + outline
            self.d.ellipse([(x - ro) * S, (y - ro) * S, (x + ro) * S, (y + ro) * S], fill=self._col(0))
        self.d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=self._col(tone, red))

    def ribbon(self, axis, front, back, tones, mul=1.0, flip=False, outline=1.0, red=False,
               ramp=RAMP):
        """Shaped body part along an axis with shading across its width."""
        axis = np.asarray(axis, float)
        tan = np.gradient(axis, axis=0)
        tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-6)
        nrm = np.stack([tan[:, 1], -tan[:, 0]], axis=1) * (-1 if flip else 1)
        F = axis + nrm * np.asarray(front)[:, None]
        B = axis + nrm * np.asarray(back)[:, None]
        tones = np.broadcast_to(np.asarray(tones, float), (len(axis),))
        self.poly(list(F) + list(B[::-1]), float(tones.mean()) * mul, red, outline)
        k = len(ramp)
        for j in range(k):
            P0 = B + (F - B) * (j / k)
            P1 = B + (F - B) * ((j + 1) / k)
            for i in range(len(axis) - 1):
                self.d.polygon([tuple(P0[i] * S), tuple(P1[i] * S), tuple(P1[i + 1] * S), tuple(P0[i + 1] * S)],
                               fill=self._col(tones[i] * ramp[j] * mul, red))

    def strand(self, pts, r0, r1, tone, red=False, outline=0.8):
        """Hair / cloth strand along simulated points."""
        pts = np.asarray(pts, float)
        n = len(pts)
        rad = np.linspace(r0, r1, n)
        self.ribbon(pts, rad, -rad, tone, outline=outline, red=red, ramp=[0.55, 1.2, 0.9])

    def render(self):
        small = np.asarray(self.im.resize((FW, FH), Image.BOX)).astype(float) / 255.0
        alpha = small[..., 3]
        inside = alpha > 0.5
        safe = np.maximum(alpha, 1e-6)
        lum = np.where(alpha > 0, small[..., 0] / safe, 0)
        red = (small[..., 1] / safe > 0.5) & inside
        thr = np.tile(BAYER, (FH // 4 + 1, FW // 4 + 1))[:FH, :FW]
        lit = (lum > thr) & inside

        pad = np.pad(inside, 1)
        rim = inside & (~pad[:-2, 1:-1] | ~pad[1:-1, 2:])          # light from upper front
        back = inside & (~pad[1:-1, :-2] | ~pad[2:, 1:-1]) & ~rim  # faint back edge
        yy, xx = np.mgrid[0:FH, 0:FW]
        back &= (xx + yy) % 2 == 0

        out = np.zeros((FH, FW, 4), np.uint8)
        out[inside] = (*BLACK, 255)
        out[(lit | rim | back) & ~red] = (*WHITE, 255)
        out[red & (lit | rim)] = (*RED, 255)
        return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------- body shapes
#               s,  front, back
TORSO_P = [(-0.15, 2.5, -5.5), (-0.07, 5.4, -8.8), (0.03, 6.0, -9.6), (0.13, 5.9, -8.4),
           (0.26, 5.4, -5.6), (0.38, 4.9, -4.7), (0.50, 5.8, -5.4), (0.60, 9.6, -6.3),
           (0.68, 12.2, -6.9), (0.77, 9.8, -7.1), (0.87, 6.0, -6.4), (0.95, 3.8, -4.8),
           (1.00, 2.9, -3.4)]
THIGH_P = [(0, 6.4, -7.2), (0.2, 6.6, -6.8), (0.5, 5.4, -5.2), (0.8, 4.2, -4.0), (1, 3.8, -3.6)]
SHIN_P = [(0, 3.8, -3.8), (0.22, 3.6, -5.4), (0.45, 3.1, -4.8), (0.75, 2.6, -3.1), (1, 2.4, -2.6)]
UPPER_P = [(0, 3.3, -3.7), (0.4, 3.1, -3.2), (1, 2.6, -2.6)]
FORE_P = [(0, 2.7, -2.7), (0.3, 2.9, -2.6), (1, 2.0, -2.0)]
FOOT = [(-3.9, 0), (-4.2, 4), (-3.2, 8), (3.4, 8), (4.6, 5.2), (9.2, 3.4), (11, 1.6), (10.6, 0)]
FACE = [(-1.5, 6.4), (3.4, 6.6), (5.7, 4.2), (6.3, 1.9), (6.0, 0.7), (7.8, -1.2), (6.3, -2.0),
        (6.7, -3.0), (6.3, -3.9), (6.0, -4.7), (5.5, -6.3), (3.0, -7.3), (-0.6, -5.4),
        (-2.4, -1.0)]
FRINGE = [(-2, 7.4), (3.6, 7.5), (6.2, 5.2), (6.5, 3.2), (4.4, 4.0), (1.8, 3.2), (0.2, 0.6),
          (-0.8, -3.6), (-2.6, -2.0)]


def ik_leg(hip, ankle):
    """Two-bone IK, knee bends forward."""
    v = ankle - hip
    d = float(np.linalg.norm(v))
    d = min(max(d, 6.0), THIGH + SHIN - 0.15)
    v = v / np.linalg.norm(v)
    ankle = hip + v * d
    cosa = (THIGH ** 2 + d ** 2 - SHIN ** 2) / (2 * THIGH * d)
    sina = math.sqrt(max(0.0, 1 - cosa ** 2))
    perp = np.array([v[1], -v[0]])
    return hip + THIGH * (cosa * v + sina * perp), ankle


def limb(c, a, b, table, tones, mul, n=14):
    s = np.linspace(0, 1, n)
    f, bk = profile(table, s)
    c.ribbon(a + (b - a) * s[:, None], f, bk, tones(s), mul)


def draw_leg(c, hip, ankle, pitch, mul, near):
    knee, ankle = ik_leg(hip, ankle)
    strap = (lambda s: (s > 0.42) & (s < 0.52)) if near else (lambda s: s < 0)
    c.circle(hip, 6.5, SHORTS * mul * 0.8, outline=1.0)
    c.circle(knee, 3.6, SKIN * mul * 0.75, outline=1.0)
    limb(c, hip, knee, THIGH_P,
         lambda s: np.where(s < 0.2, SHORTS, np.where(strap(s), STRAP, SKIN)), mul)
    # foot
    f = np.array([math.cos(math.radians(pitch)), -math.sin(math.radians(pitch))])
    u = np.array([-f[1], f[0]]) * -1
    u = np.array([-math.sin(math.radians(pitch)), -math.cos(math.radians(pitch))])
    c.poly([ankle + f * x + u * (y - ANKLE_H) for x, y in FOOT], BOOT * mul * 1.2, outline=1.0)
    c.poly([ankle + f * x + u * (y - ANKLE_H) for x, y in
            [(-3.9, 0), (-3.9, 1.3), (10.8, 1.3), (10.6, 0)]], BELT * mul)
    limb(c, knee, ankle, SHIN_P,
         lambda s: np.where(s < 0.4, SKIN, np.where(s < 0.47, BELT, BOOT * 1.25)), mul)
    if near:  # small sheath on the thigh strap
        d = (knee - hip) / THIGH
        n = np.array([d[1], -d[0]])
        p = hip + d * THIGH * 0.47
        c.poly([p + n * 1.5 + d * -2, p + n * 4.6 + d * -2, p + n * 4.2 + d * 7, p + n * 2 + d * 7],
               BELT, outline=0.8)


def draw_arm(c, shoulder, upper, bend, mul):
    elbow = shoulder + down(upper) * UPPER
    fdir = down(upper + bend)
    wrist = elbow + fdir * FORE
    c.circle(shoulder, 3.5, SKIN * mul * 0.9, outline=1.0)
    c.circle(elbow, 2.6, SKIN * mul * 0.75, outline=1.0)
    limb(c, shoulder, elbow, UPPER_P, lambda s: np.full_like(s, SKIN), mul, n=8)
    limb(c, elbow, wrist, FORE_P, lambda s: np.where(s > 0.72, GLOVE, SKIN), mul, n=8)
    tip = wrist + fdir * 4.2
    n = np.array([fdir[1], -fdir[0]])
    c.poly([wrist + n * 2.3, tip + n * 1.9, tip + fdir * 1.6, tip - n * 1.7, wrist - n * 2.1],
           (GLOVE + 0.25) * mul, outline=0.9)


def spine_points(base, lean, curl, s):
    """Positions along the spine; angle from vertical grows with curl."""
    pts, p = {}, np.array(base, float)
    order = sorted(s, key=abs)
    zero = np.array(base, float)
    out = np.zeros((len(s), 2))
    for i, sv in enumerate(s):
        steps = max(2, int(abs(sv) * 24))
        p = zero.copy()
        for k in range(steps):
            sm = sv * (k + 0.5) / steps
            _, up = frame_of(lean + curl * sm)
            p = p + up * SPINE * sv / steps
        out[i] = p
    return out


def skeleton(pose):
    """World positions of the main joints for a pose."""
    hip = np.array([HIP_X + pose.get("hip_dx", 0.0), GROUND - ANKLE_H - pose["hip_h"]])
    lean, curl = pose["lean"], pose.get("curl", 0.0)
    neck = spine_points(hip, lean, curl, [1.0])[0]
    nang = (lean + curl) * 0.55 + pose.get("head", 0.0)
    _, nup = frame_of(nang)
    head = neck + nup * NECK
    return hip, neck, head, nang


def anchors(pose):
    hip, neck, head, nang = skeleton(pose)
    f, u = frame_of(nang)
    return head + f * -5.6 + u * 4.2, neck + f * -3.2 + u * 1.5


def draw_pose(pose, hair, scarf_a, scarf_b):
    c = Canvas()
    hip, neck, head, nang = skeleton(pose)
    lean, curl = pose["lean"], pose.get("curl", 0.0)
    breath = pose.get("breath", 0.0)
    twist = pose.get("twist", 0.0)

    hf, _ = frame_of(lean)
    hipj = hip + hf * -1.2
    sh = spine_points(hip, lean, curl, [0.86])[0] + np.array([0, -0.7 * breath])
    shf, _ = frame_of(lean + curl * 0.86)
    ank = lambda k: np.array([HIP_X + pose[k + "_x"], GROUND - ANKLE_H - pose[k + "_h"]])

    # ---- far side
    draw_arm(c, sh + shf * (1.5 + twist), pose["fa_up"], pose["fa_bend"], FAR)
    draw_leg(c, hipj + hf * 1.0, ank("f"), pose["f_pitch"], FAR, False)

    # ---- scarf tails
    c.strand(scarf_b, 2.6, 1.0, 0.55, red=True)
    c.strand(scarf_a, 2.9, 1.1, 0.95, red=True)

    # ---- torso
    s = np.linspace(-0.15, 1.0, 40)
    f, b = profile(TORSO_P, s)
    f = f * (1 + 0.05 * breath * np.clip((s - 0.45) * 4, 0, 1))
    tones = np.where(s < 0.16, SHORTS, np.where(s < 0.21, BELT, np.where(s < 0.52, SKIN,
                     np.where(s < 0.90, TOP, SKIN))))
    c.ribbon(spine_points(hip, lean, curl, s), f, b, tones, flip=True,
             ramp=[0.5, 0.8, 1.05, 1.2, 1.5, 1.05])
    buckle = spine_points(hip, lean, curl, [0.185])[0] + hf * 5.4
    c.circle(buckle, 1.5, 1.0, red=True)

    # ---- near leg
    draw_leg(c, hipj, ank("n"), pose["n_pitch"], 1.0, True)

    # ---- neck + head
    hfw, hup = frame_of(nang)
    P = lambda x, y: head + hfw * x + hup * y
    c.ribbon(np.linspace(neck, head + hup * -4, 5), [2.6] * 5, [-2.4] * 5, SKIN * 0.8, flip=True)
    c.circle(P(-1.0, 0.8), 7.3, HAIR, outline=1.0)
    c.circle(P(-2.6, 2.6), 3.2, HAIR + 0.35)
    c.poly([P(x, y) for x, y in FACE], SKIN)
    c.poly([P(x, y) for x, y in [(2.0, -7.0), (5.4, -6.2), (5.8, -4.9), (-0.4, -5.2)]], SKIN * 0.6)
    c.poly([P(x, y) for x, y in FRINGE], HAIR, outline=0.5)
    c.poly([P(x, y) for x, y in [(3.4, 1.2), (5.5, 1.5), (5.4, 0.3), (3.6, 0.2)]], 0.0)     # eye
    c.circle(P(6.0, -3.5), 0.9, 1.0, red=True)                                              # lips

    # ---- ponytail + scarf wrap
    c.strand(hair, 3.3, 0.9, HAIR + 0.08)
    c.circle(hair[0], 2.3, 1.0, red=True, outline=0.6)
    wrap = np.linspace(neck + hfw * -3.4 + hup * 0.2, neck + hfw * 3.4 + hup * -1.6, 5)
    c.ribbon(wrap, [2.6] * 5, [-2.6] * 5, 0.95, red=True, ramp=[0.6, 1.1, 0.9])

    # ---- near arm
    draw_arm(c, sh + shf * (-1.0 - twist), pose["na_up"], pose["na_bend"], 1.0)
    return c.render()


# ---------------------------------------------------------------- cloth / hair
class Chain:
    def __init__(self, n, seg):
        self.n, self.seg = n, seg
        self.p = np.zeros((n, 2))
        self.q = np.zeros((n, 2))
        self.started = False

    def step(self, anchor, wind, t, gravity=0.16, damp=0.90, flutter=0.5):
        if not self.started:
            d = np.array(wind) + np.array([0, gravity])
            d = d / max(np.linalg.norm(d), 1e-6)
            self.p = anchor + np.arange(self.n)[:, None] * d * self.seg
            self.q = self.p.copy()
            self.started = True
        vel = (self.p - self.q) * damp
        self.q = self.p.copy()
        i = np.arange(self.n)
        wave = np.sin(i * 0.9 - t * 2 * math.pi * 3) * flutter * (i / self.n)
        acc = np.array(wind) + np.array([0, gravity])
        speed = np.linalg.norm(wind)
        self.p = self.p + vel + acc + np.stack([np.zeros(self.n), wave * speed * 2.2], 1)
        self.p[0] = anchor
        for _ in range(12):
            for k in range(1, self.n):
                d = self.p[k] - self.p[k - 1]
                ln = np.linalg.norm(d) or 1e-6
                self.p[k] = self.p[k - 1] + d / ln * self.seg
        return self.p.copy()


def simulate(poses, loop):
    """Run hair and scarf physics over the animation; returns per-frame points."""
    chains = [Chain(13, 2.9), Chain(11, 2.8), Chain(9, 2.7)]
    sub = 4
    n = len(poses)
    rounds = 5 if loop else 1
    result = None
    if not loop:  # settle on the first pose
        for _ in range(60):
            a_h, a_s = anchors(poses[0])
            w = (poses[0].get("wind_x", 0.0), poses[0].get("wind_y", 0.0))
            for ch, a in zip(chains, (a_h, a_s, a_s + np.array([0.0, 1.6]))):
                ch.step(a, w, 0.0)
    for r in range(rounds):
        result = []
        for i in range(n):
            nxt = poses[(i + 1) % n] if loop else poses[min(i + 1, n - 1)]
            for k in range(sub):
                u = (k + 1) / sub
                a0, b0 = anchors(poses[i])
                a1, b1 = anchors(nxt)
                a_h, a_s = a0 + (a1 - a0) * u, b0 + (b1 - b0) * u
                w = (poses[i].get("wind_x", 0.0), poses[i].get("wind_y", 0.0))
                t = (i + u) / n
                out = [chains[0].step(a_h, np.array(w) * 0.8, t, flutter=0.35),
                       chains[1].step(a_s, w, t + 0.3, gravity=0.10),
                       chains[2].step(a_s + np.array([0.0, 1.6]), np.array(w) * 0.9, t + 0.62,
                                      gravity=0.13)]
            result.append(out)
    # frame i should show the state when the body is at pose i
    return result[-1:] + result[:-1] if loop else [result[0]] + result[:-1]


# ---------------------------------------------------------------- animations
# Run gait: phase 0 = foot strike. Ankle position relative to the hip column.
RUN_X = [(0.00, 14), (0.08, 5.5), (0.20, -6), (0.33, -20), (0.40, -28), (0.50, -32),
         (0.62, -18), (0.75, 6), (0.88, 20), (0.96, 17.5)]
RUN_H = [(0.00, 1.5), (0.08, 0), (0.20, 0), (0.33, 3), (0.40, 8), (0.50, 24),
         (0.62, 33), (0.75, 25), (0.88, 12), (0.96, 4.5)]
RUN_PITCH = [(0.00, 12), (0.08, 0), (0.20, 0), (0.33, -28), (0.40, -58), (0.50, -85),
             (0.62, -75), (0.75, -35), (0.88, 5), (0.96, 14)]


def run_pose(p):
    def arm(q):  # arm swings opposite to the same-side leg
        s = math.cos(2 * math.pi * q)
        return -8 - 38 * s, 88 - 16 * s

    pose = dict(hip_h=51.5 + 2.0 * math.cos(4 * math.pi * (p - 0.45)),
                hip_dx=0.8 * math.sin(4 * math.pi * (p - 0.2)),
                lean=12 + 2.0 * math.cos(4 * math.pi * (p - 0.1)), curl=4,
                head=-6 + 1.5 * math.cos(4 * math.pi * (p - 0.2)),
                twist=1.6 * math.cos(2 * math.pi * p), breath=0.3,
                wind_x=-0.62, wind_y=0.0)
    for k, q in (("n", p), ("f", p + 0.5)):
        pose[k + "_x"] = hermite(RUN_X, q)
        pose[k + "_h"] = hermite(RUN_H, q)
        pose[k + "_pitch"] = hermite(RUN_PITCH, q)
    pose["na_up"], pose["na_bend"] = arm(p)
    pose["fa_up"], pose["fa_bend"] = arm(p + 0.5)
    return pose


def idle_pose(t):
    b = math.sin(2 * math.pi * t)
    sway = math.sin(2 * math.pi * t - 0.9)
    return dict(hip_h=53.0 - 0.5 * (b + 1) * 0.5, hip_dx=0.6 * sway, lean=-2.5 + 0.6 * sway,
                curl=3.0 - 1.0 * b, head=-1.0 + 1.2 * sway, breath=b, twist=0.0,
                n_x=7.5, n_h=0.0, n_pitch=0.0, f_x=-6.0, f_h=0.0, f_pitch=0.0,
                na_up=-7 + 1.5 * sway, na_bend=16 + 3 * b, fa_up=9 - 1.5 * sway, fa_bend=22 + 3 * b,
                wind_x=-0.10 - 0.05 * math.sin(2 * math.pi * t + 1.0), wind_y=0.0)


JUMP_KEYS = [
    (0.00, dict(hip_h=52.5, lean=4, curl=3, head=0, n_x=7, n_h=0, n_pitch=0, f_x=-6, f_h=0,
                f_pitch=0, na_up=-8, na_bend=20, fa_up=8, fa_bend=24, wind_x=-0.1, wind_y=0)),
    (0.16, dict(hip_h=39, lean=30, curl=14, head=-16, n_x=8, n_h=0, n_pitch=0, f_x=-6, f_h=0,
                f_pitch=0, na_up=-62, na_bend=28, fa_up=-48, fa_bend=34, wind_x=-0.1, wind_y=0.1)),
    (0.28, dict(hip_h=53.6, lean=5, curl=-4, head=-6, n_x=3, n_h=2.5, n_pitch=-42, f_x=-5,
                f_h=3, f_pitch=-48, na_up=118, na_bend=26, fa_up=84, fa_bend=40,
                wind_x=-0.2, wind_y=0.35)),
    (0.42, dict(hip_h=53, lean=6, curl=-2, head=-4, n_x=15, n_h=22, n_pitch=-18, f_x=-11,
                f_h=9, f_pitch=-62, na_up=150, na_bend=28, fa_up=104, fa_bend=46,
                wind_x=-0.3, wind_y=0.45)),
    (0.56, dict(hip_h=53, lean=9, curl=4, head=-2, n_x=16, n_h=27, n_pitch=-12, f_x=-15,
                f_h=17, f_pitch=-58, na_up=96, na_bend=52, fa_up=-34, fa_bend=62,
                wind_x=-0.3, wind_y=0.0)),
    (0.72, dict(hip_h=53, lean=3, curl=0, head=2, n_x=9, n_h=7, n_pitch=-14, f_x=-6, f_h=3,
                f_pitch=-30, na_up=64, na_bend=58, fa_up=-72, fa_bend=44,
                wind_x=-0.25, wind_y=-0.5)),
    (0.84, dict(hip_h=40.5, lean=27, curl=12, head=-14, n_x=9, n_h=0, n_pitch=0, f_x=-7, f_h=0,
                f_pitch=0, na_up=34, na_bend=44, fa_up=-24, fa_bend=34, wind_x=-0.15, wind_y=-0.3)),
    (1.00, dict(hip_h=52.5, lean=4, curl=3, head=0, n_x=7, n_h=0, n_pitch=0, f_x=-6, f_h=0,
                f_pitch=0, na_up=-8, na_bend=20, fa_up=8, fa_bend=24, wind_x=-0.1, wind_y=0)),
]


def jump_pose(t):
    names = JUMP_KEYS[0][1].keys()
    pose = {k: hermite([(kt, kv[k]) for kt, kv in JUMP_KEYS], t, periodic=False) for k in names}
    pose.update(twist=0.0, breath=0.0)
    return pose


ANIMS = {  # name: (poses, loops, gif frame time in ms)
    "idle": ([idle_pose(i / 16) for i in range(16)], True, 140),
    "run": ([run_pose(i / 20) for i in range(20)], True, 30),
    "jump": ([jump_pose(i / 17) for i in range(18)], False, 50),
}


# ---------------------------------------------------------------- output
def strip(frames, per_row=None):
    per_row = per_row or len(frames)
    rows = math.ceil(len(frames) / per_row)
    im = Image.new("RGBA", (FW * per_row, FH * rows), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        im.paste(f, ((i % per_row) * FW, (i // per_row) * FH))
    return im


def on_black(im, scale):
    bg = Image.new("RGBA", im.size, (*BLACK, 255))
    bg.alpha_composite(im)
    return bg.convert("RGB").resize((im.width * scale, im.height * scale), Image.NEAREST)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for old in os.listdir(OUT_DIR):
        os.remove(os.path.join(OUT_DIR, old))
    rendered = {}
    for name, (poses, loop, ms) in ANIMS.items():
        sim = simulate(poses, loop)
        frames = [draw_pose(p, *s) for p, s in zip(poses, sim)]
        rendered[name] = frames
        strip(frames).save(os.path.join(OUT_DIR, f"heroine_{name}.png"))
        gif = [on_black(f, 4) for f in frames]
        gif[0].save(os.path.join(OUT_DIR, f"preview_{name}.gif"), save_all=True,
                    append_images=gif[1:], duration=ms, loop=0)

    rows = [strip(rendered["idle"][::2]), strip(rendered["run"][:10]), strip(rendered["run"][10:]),
            strip(rendered["jump"][::2])]
    sheet = Image.new("RGBA", (max(r.width for r in rows), FH * len(rows)), (0, 0, 0, 0))
    for i, r in enumerate(rows):
        sheet.paste(r, (0, i * FH))
    on_black(sheet, 2).save(os.path.join(OUT_DIR, "preview_sheet.png"))
    print("wrote", sorted(os.listdir(OUT_DIR)))


if __name__ == "__main__":
    main()
