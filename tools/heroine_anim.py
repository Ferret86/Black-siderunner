#!/usr/bin/env python3
"""Animations for the heroine cut-out rig, plus a preview renderer.

Poses are computed here (IK legs, gait curves, hair/scarf physics) and written
as per-part rotations to game/art/heroine/anims.json for Godot.  The same data
is rendered to preview GIFs so the motion can be judged without the engine.

Usage: python3 tools/heroine_anim.py
"""
import json
import math
import os

import cv2
import numpy as np
from PIL import Image

RIG_DIR = "game/art/heroine"
PREVIEW_DIR = "docs/preview"

rig = json.load(open(os.path.join(RIG_DIR, "rig.json")))
PARTS = rig["parts"]
J = {k: np.array(v, float) for k, v in rig["joints"].items()}
THIGH_V = J["knee"] - J["hip"]
SHIN_V = J["ankle"] - J["knee"]
THIGH_L, SHIN_L = np.linalg.norm(THIGH_V), np.linalg.norm(SHIN_V)
ANKLE_H = rig["ground_y"] - J["ankle"][1]
UNIT = (THIGH_L + SHIN_L) / 54.0          # gait tables are written for a 54-unit leg

CHAINS = {  # name: (parts, rest points along the chain)
    "pony": (["pony1", "pony2", "pony3"], [(333, 62), (292, 150), (276, 240), (275, 335)]),
    "scarf": (["scarf1", "scarf2"], [(346, 217), (337, 300), (330, 395)]),
}
FAR_OFFSET = {"far_thigh": (10.0, 0.0), "far_upper_arm": (14.0, -2.0)}


def ang(v):
    return math.atan2(v[1], v[0])


def hermite(keys, t):
    """Periodic smooth interpolation through (phase, value) keys without overshoot."""
    keys = sorted(keys)
    t %= 1.0
    ext = [(k[0] - 1, k[1]) for k in keys[-2:]] + keys + [(k[0] + 1, k[1]) for k in keys[:2]]
    ts, vs = [k[0] for k in ext], [k[1] for k in ext]

    def slope(i):
        a, b = vs[i] - vs[i - 1], vs[i + 1] - vs[i]
        return 0.0 if a * b <= 0 else (vs[i + 1] - vs[i - 1]) / (ts[i + 1] - ts[i - 1])

    for i in range(1, len(ext) - 2):
        if ts[i] <= t <= ts[i + 1]:
            h = ts[i + 1] - ts[i]
            u = (t - ts[i]) / h
            return ((2 * u ** 3 - 3 * u ** 2 + 1) * vs[i] + (u ** 3 - 2 * u ** 2 + u) * slope(i) * h
                    + (-2 * u ** 3 + 3 * u ** 2) * vs[i + 1] + (u ** 3 - u ** 2) * slope(i + 1) * h)
    return vs[2]


# ---------------------------------------------------------------- posing
def leg_ik(hip, ankle, pitch_deg, base_rot):
    """Rotations (thigh, shin, foot; local, radians) that put the ankle on its target."""
    v = ankle - hip
    d = min(max(np.linalg.norm(v), 40.0), THIGH_L + SHIN_L - 1.0)
    v = v / np.linalg.norm(v)
    cosa = (THIGH_L ** 2 + d ** 2 - SHIN_L ** 2) / (2 * THIGH_L * d)
    sina = math.sqrt(max(0.0, 1 - cosa ** 2))
    perp = np.array([v[1], -v[0]])                      # towards the front for a hanging leg
    knee = hip + THIGH_L * (cosa * v + sina * perp)
    foot_end = hip + v * d
    thigh_w = ang(knee - hip) - ang(THIGH_V)
    shin_w = ang(foot_end - knee) - ang(SHIN_V)
    foot_w = -math.radians(pitch_deg)
    return thigh_w - base_rot, shin_w - thigh_w, foot_w - shin_w


def build_pose(p):
    """p: dict with root, body angles (deg), ankle targets, arm angles.  Returns part rotations."""
    rot = {}
    pelvis_w = math.radians(p["pelvis"])
    rot["pelvis"] = pelvis_w
    rot["chest"] = math.radians(p["chest"])
    rot["head"] = math.radians(p["head"])
    root = np.array(p["root"], float)                   # world position of the hip joint
    for side, far in (("n", ""), ("f", "far_")):
        hip = root + (np.array(FAR_OFFSET["far_thigh"]) if far else 0)
        target = np.array([root[0] + p[side + "_x"], -ANKLE_H - p[side + "_h"]])
        th, sh, ft = leg_ik(hip, target, p[side + "_pitch"], pelvis_w)
        rot[far + "thigh"], rot[far + "shin"], rot[far + "foot"] = th, sh, ft
        up, bend = p[side + "a_up"], p[side + "a_bend"]
        chest_w = pelvis_w + rot["chest"]
        rot[far + "upper_arm"] = -math.radians(up) - chest_w
        rot[far + "forearm"] = -math.radians(bend)
        rot[far + "hand"] = -math.radians(p.get(side + "a_hand", 8.0))
    return dict(root=root, rot=rot, twist=p.get("twist", 0.0))


def matrices(pose):
    """World matrix (source pixels -> world) for every drawable part."""
    rot, root = pose["rot"], pose["root"]
    out = {}

    def mat(name):
        if name in out:
            return out[name]
        base = name[4:] if name.startswith("far_") else name
        part = PARTS[base]
        parent = part["parent"]
        far = name.startswith("far_")
        attach = np.array(part["attach"], float)
        if base == "upper_arm":
            attach = attach + np.array([-pose["twist"] if not far else pose["twist"], 0.0])
        if name in FAR_OFFSET:
            attach = attach + np.array(FAR_OFFSET[name])
        if parent is None:
            pm = np.eye(3)
            pm[:2, 2] = root - attach                  # put the hip joint at the root position
        else:
            pname = ("far_" + parent) if far and ("far_" + parent) in rot else parent
            pm = mat(pname)
        a = rot.get(name, 0.0)
        c, s = math.cos(a), math.sin(a)
        t1 = np.array([[1, 0, attach[0]], [0, 1, attach[1]], [0, 0, 1.0]])
        r = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.0]])
        t2 = np.array([[1, 0, -part["pivot"][0]], [0, 1, -part["pivot"][1]], [0, 0, 1.0]])
        out[name] = pm @ t1 @ r @ t2
        return out[name]

    for name in rig["draw_order"]:
        mat(name)
    return out


# ---------------------------------------------------------------- hair and scarf
class Chain:
    def __init__(self, pts):
        self.rest = np.array(pts, float)
        self.seg = np.linalg.norm(np.diff(self.rest, axis=0), axis=1)
        self.p = None
        self.q = None

    def step(self, anchor, wind, gravity=1.1, damp=0.90, t=0.0, flutter=0.0):
        n = len(self.rest)
        if self.p is None:
            self.p = anchor + (self.rest - self.rest[0])
            self.q = self.p.copy()
        vel = (self.p - self.q) * damp
        self.q = self.p.copy()
        wave = np.array([[0.0, math.sin(i * 1.3 - t * 2 * math.pi * 2) * flutter * i] for i in range(n)])
        self.p = self.p + vel + np.array(wind) + np.array([0.0, gravity]) + wave
        self.p[0] = anchor
        for _ in range(10):
            for k in range(1, n):
                d = self.p[k] - self.p[k - 1]
                self.p[k] = self.p[k - 1] + d / (np.linalg.norm(d) or 1e-6) * self.seg[k - 1]
        return self.p.copy()


def add_chains(poses, loop, wind):
    """Simulate ponytail and scarf over the animation and store their segment rotations."""
    chains = {name: Chain(pts) for name, (_, pts) in CHAINS.items()}
    sub = 3
    n = len(poses)
    rounds = 6 if loop else 1
    for r in range(rounds):
        for i in range(n):
            pose = poses[i]
            for k in range(sub):
                mats = matrices(pose)
                for name, (parts, pts) in CHAINS.items():
                    parent = PARTS[parts[0]]["parent"]
                    anchor = (mats[parent] @ np.array([pts[0][0], pts[0][1], 1.0]))[:2]
                    scale = 1.0 if name == "pony" else 1.25
                    world = chains[name].step(anchor, np.array(wind) * scale, t=(i + k / sub) / n,
                                              flutter=0.35 * abs(wind[0]))
            if r == rounds - 1:
                for name, (parts, pts) in CHAINS.items():
                    parent = PARTS[parts[0]]["parent"]
                    m = matrices(pose)[parent]
                    prev = math.atan2(m[1, 0], m[0, 0])
                    world = chains[name].p
                    for j, part in enumerate(parts):
                        rest = np.array(pts[j + 1]) - np.array(pts[j])
                        w = ang(world[j + 1] - world[j]) - ang(rest)
                        pose["rot"][part] = (w - prev + math.pi) % (2 * math.pi) - math.pi
                        prev = w


# ---------------------------------------------------------------- animations
RUN_X = [(0.00, 14), (0.08, 5.5), (0.20, -6), (0.33, -20), (0.40, -28), (0.50, -32),
         (0.62, -18), (0.75, 6), (0.88, 20), (0.96, 17.5)]
RUN_H = [(0.00, 1.5), (0.08, 0), (0.20, 0), (0.33, 3), (0.40, 8), (0.50, 24),
         (0.62, 33), (0.75, 25), (0.88, 12), (0.96, 4.5)]
RUN_PITCH = [(0.00, 12), (0.08, 0), (0.20, 0), (0.33, -28), (0.40, -58), (0.50, -85),
             (0.62, -75), (0.75, -35), (0.88, 5), (0.96, 14)]


def run_pose(t):
    c2 = lambda ph: math.cos(4 * math.pi * (t - ph))
    hip_h = (51.3 + 2.0 * c2(0.45)) * UNIT
    p = dict(root=(0.8 * UNIT * math.sin(4 * math.pi * (t - 0.2)), -ANKLE_H - hip_h),
             pelvis=6 + 1.5 * c2(0.1), chest=7 + 1.5 * c2(0.15), head=-9 + 1.5 * c2(0.25),
             twist=9 * math.cos(2 * math.pi * t))
    for side, q in (("n", t), ("f", t + 0.5)):
        p[side + "_x"] = hermite(RUN_X, q) * UNIT
        p[side + "_h"] = hermite(RUN_H, q) * UNIT
        p[side + "_pitch"] = hermite(RUN_PITCH, q)
        s = math.cos(2 * math.pi * q)                    # arm swings opposite to its leg
        p[side + "a_up"] = -6 - 40 * s
        p[side + "a_bend"] = 86 - 18 * s
        p[side + "a_hand"] = 10
    return build_pose(p)


def idle_pose(t):
    b = math.sin(2 * math.pi * t)
    sway = math.sin(2 * math.pi * t - 0.9)
    hip_h = THIGH_L + SHIN_L - 6 - 2.0 * (b + 1)
    p = dict(root=(4 * sway, -ANKLE_H - hip_h), pelvis=0.6 * sway, chest=-1.0 - 1.2 * b,
             head=0.8 + 1.0 * sway, twist=0.0,
             n_x=22, n_h=0, n_pitch=0, f_x=-42, f_h=0, f_pitch=0,
             na_up=-4 + 1.5 * sway, na_bend=10 + 3 * b, na_hand=6,
             fa_up=6 - 1.5 * sway, fa_bend=14 + 3 * b, fa_hand=6)
    return build_pose(p)


ANIMS = {  # name: (pose function, frames, loop, seconds per loop, wind)
    "run": (run_pose, 24, True, 0.66, (-7.0, 0.0)),
    "idle": (idle_pose, 24, True, 3.2, (-0.5, 0.0)),
}


# ---------------------------------------------------------------- preview renderer
_images = {}


def part_image(name):
    if name not in _images:
        im = np.asarray(Image.open(os.path.join(RIG_DIR, name + ".png"))).astype(np.float32) / 255.0
        im[..., :3] *= im[..., 3:]                       # premultiplied alpha
        _images[name] = im
    return _images[name]


def render(pose, size=(620, 640), origin=(330, 610), scale=0.5):
    canvas = np.zeros((size[1], size[0], 4), np.float32)
    mats = matrices(pose)
    view = np.array([[scale, 0, origin[0]], [0, scale, origin[1]], [0, 0, 1.0]])
    for name in rig["draw_order"]:
        base = name[4:] if name.startswith("far_") else name
        part = PARTS[base]
        shift = np.array([[1, 0, part["origin"][0]], [0, 1, part["origin"][1]], [0, 0, 1.0]])
        m = view @ mats[name] @ shift
        layer = cv2.warpAffine(part_image(base), m[:2], size, flags=cv2.INTER_AREA if scale < 0.6 else cv2.INTER_LINEAR)
        if name.startswith("far_"):
            layer = layer * np.array([0.66, 0.62, 0.68, 1.0], np.float32)
        canvas = layer + canvas * (1 - layer[..., 3:])
    return canvas


def to_image(canvas, bg=(58, 66, 74)):
    rgb = canvas[..., :3] + np.array(bg, np.float32) / 255.0 * (1 - canvas[..., 3:])
    return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))


def main():
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    export = {}
    for name, (fn, frames, loop, seconds, wind) in ANIMS.items():
        poses = [fn(i / frames) for i in range(frames)]
        add_chains(poses, loop, wind)
        export[name] = dict(loop=loop, length=seconds, frames=[
            dict(root=[round(float(v), 2) for v in p["root"]], twist=round(float(p["twist"]), 2),
                 rot={k: round(float(v), 4) for k, v in p["rot"].items()}) for p in poses])
        images = [to_image(render(p)) for p in poses]
        images[0].save(os.path.join(PREVIEW_DIR, f"heroine_{name}.gif"), save_all=True,
                       append_images=images[1:], duration=max(20, int(seconds * 1000 / frames)), loop=0)
        step = max(1, frames // 8)
        sheet = Image.new("RGB", (images[0].width * 8 // 2, images[0].height // 2))
        for i in range(8):
            small = images[i * step].resize((images[0].width // 2, images[0].height // 2), Image.LANCZOS)
            sheet.paste(small, (i * small.width, 0))
        sheet.save(os.path.join(PREVIEW_DIR, f"heroine_{name}_frames.png"))
    with open(os.path.join(RIG_DIR, "anims.json"), "w") as f:
        json.dump(export, f)
    print("wrote", sorted(os.listdir(PREVIEW_DIR)))


if __name__ == "__main__":
    main()
