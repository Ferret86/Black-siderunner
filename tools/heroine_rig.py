#!/usr/bin/env python3
"""Cuts the heroine parts sheet into rig parts.

Reads art/heroine/heroine_parts_01.png and writes one PNG per body part plus
rig.json (pivots, parents, draw order) to game/art/heroine/.
All coordinates below are pixels in the parts sheet.

Usage: python3 tools/heroine_rig.py
"""
import json
import os

import cv2
import numpy as np
from PIL import Image, ImageDraw

from rig_common import load_keyed

OUT = "game/art/heroine"

# ---------------------------------------------------------------- joints
HIP = (405, 487)
WAIST = (428, 408)
NECK = (405, 174)
SHOULDER = (388, 246)          # on the body
KNEE = (400, 745)
ANKLE = (385, 1045)
PONY = [(333, 62), (292, 150), (276, 240)]
SCARF = [(346, 217), (337, 300)]
ARM_SHOULDER = (642, 241)      # on the separate arm
ELBOW = (648, 383)
WRIST = (655, 497)

# ---------------------------------------------------------------- regions
PELVIS = [(350, 410), (372, 410), (420, 422), (460, 436), (480, 441), (495, 446), (495, 581),
          (446, 581), (446, 593), (371, 593), (371, 582), (320, 582), (320, 440)]
HEAD = [(340, 18), (475, 18), (495, 60), (495, 140), (472, 172), (452, 190), (440, 196),
        (360, 180), (345, 168), (326, 150), (326, 100), (323, 84), (338, 40)]
PONYTAIL = [(340, 18), (338, 40), (323, 84), (326, 100), (327, 150), (325, 190), (314, 215),
            (309, 260), (309, 350), (215, 350), (215, 60), (260, 12)]
TAILS = [(311, 217), (345, 215), (357, 223), (364, 300), (362, 402), (311, 402)]
TORSO = [(335, 165), (480, 180), (520, 250), (520, 340), (495, 450), (340, 450), (325, 300)]
LEG = [(315, 575), (535, 575), (535, 1130), (315, 1130)]
ARM = [(598, 200), (702, 200), (702, 632), (598, 632)]
BACK_FILL = [(344, 212), (353, 212), (353, 275), (363, 314), (355, 314), (345, 275)]


def poly_mask(shape, pts):
    im = Image.new("L", (shape[1], shape[0]), 0)
    ImageDraw.Draw(im).polygon(pts, fill=255)
    return np.asarray(im) > 0


def disc(shape, centre, radius):
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    return (xx - centre[0]) ** 2 + (yy - centre[1]) ** 2 <= radius ** 2


def largest(mask):
    """Keep only the biggest connected blob of a mask (drops stray specks)."""
    n, labels, stats, _ = cv2.connectedComponentsWithStats(mask.astype(np.uint8), connectivity=8)
    if n <= 2:
        return mask
    return labels == 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))


def below(shape, y):
    yy = np.mgrid[0:shape[0], 0:shape[1]][0]
    return yy >= y


def main():
    img = load_keyed()
    shape = img.shape[:2]
    rgb, alpha = img[..., :3], img[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    red = (r > 0.35) & (g < 0.42 * r) & (b < 0.45 * r) & (alpha > 0.3)     # scarf cloth

    pelvis = poly_mask(shape, PELVIS)
    head = poly_mask(shape, HEAD) & ~(red & below(shape, 166))     # scarf only hides the neck
    pony = poly_mask(shape, PONYTAIL)
    tails = poly_mask(shape, TAILS) & (alpha > 0.05) & (g < 0.75 * r)       # everything but the green top
    tails = largest(tails)
    chest = poly_mask(shape, TORSO) & ~pelvis & ~head & ~pony & ~tails
    leg = poly_mask(shape, LEG) & ~pelvis
    arm = poly_mask(shape, ARM)

    # ---- chest: paint in the strip of the back that the scarf tails cover
    work = (np.dstack([rgb, alpha]) * 255).astype(np.uint8)
    hole = (poly_mask(shape, BACK_FILL) & tails).astype(np.uint8) * 255
    chest_rgb = cv2.inpaint(work[..., :3], cv2.dilate((tails & poly_mask(shape, TORSO)).astype(np.uint8) * 255,
                                                     np.ones((3, 3), np.uint8)), 5, cv2.INPAINT_TELEA)
    chest_img = np.dstack([chest_rgb, work[..., 3]]).copy()
    chest_img[..., 3] = np.where(hole > 0, 255, chest_img[..., 3])
    chest = largest((chest | (hole > 0)) & (chest_img[..., 3] > 40))
    # let the bare waist continue behind the belt so bending does not open a gap
    for x in range(360, 490):
        ys = np.where(chest[380:, x])[0]
        if len(ys) == 0:
            continue
        y_end = 380 + ys.max() - 2
        for y in range(y_end, min(y_end + 34, shape[0])):
            chest_img[y, x] = chest_img[y_end, x]
            chest_img[y, x, 3] = 255
            chest[y, x] = True
    head = largest(head & (work[..., 3] > 40))

    # ---- thigh: give it its own shorts leg on top, so the cloth follows when the leg lifts
    leg_img = work.copy()
    src_y = 597
    xs = np.where(work[src_y, :540, 3] > 200)[0]
    x0, x1 = xs.min(), xs.max()
    cloth_x = 458                                   # a column of plain shorts cloth incl. the cuff
    ext = np.zeros(shape, bool)
    for y in range(HIP[1] - 62, src_y):
        for x in range(x0, x1 + 1):
            inside_cap = (x - HIP[0]) ** 2 + (y - (HIP[1] + 8)) ** 2 <= 62 ** 2
            if not (inside_cap or y > HIP[1] + 40) or not (pelvis[y, x] or work[y, x, 3] < 200):
                continue
            if y < 581:
                leg_img[y, x] = work[max(y, 462), cloth_x]
            else:
                leg_img[y, x] = work[src_y, x]      # skin hidden behind the pouch
            leg_img[y, x, 3] = 255
            ext[y, x] = True
    thigh_region = (leg | ext)

    parts = {}

    def add(name, mask, pivot, parent, attach=None, source=work):
        ys_, xs_ = np.where(mask & (source[..., 3] > 0))
        pad = 2
        bx0, by0 = max(xs_.min() - pad, 0), max(ys_.min() - pad, 0)
        bx1, by1 = xs_.max() + pad + 1, ys_.max() + pad + 1
        crop = source[by0:by1, bx0:bx1].copy()
        crop[..., 3] = np.where(mask[by0:by1, bx0:bx1], crop[..., 3], 0)
        Image.fromarray(crop, "RGBA").save(os.path.join(OUT, name + ".png"))
        parts[name] = dict(origin=[int(bx0), int(by0)], size=[int(bx1 - bx0), int(by1 - by0)],
                           pivot=list(pivot), parent=parent, attach=list(attach or pivot))

    os.makedirs(OUT, exist_ok=True)
    add("pelvis", pelvis, HIP, None)
    add("chest", chest, WAIST, "pelvis", source=chest_img)
    add("head", head, NECK, "chest")
    add("pony1", pony & (~below(shape, PONY[1][1]) | disc(shape, PONY[1], 36)), PONY[0], "head")
    add("pony2", pony & ((below(shape, PONY[1][1]) & ~below(shape, PONY[2][1]))
                         | disc(shape, PONY[1], 36) | disc(shape, PONY[2], 32)), PONY[1], "pony1")
    add("pony3", pony & (below(shape, PONY[2][1]) | disc(shape, PONY[2], 32)), PONY[2], "pony2")
    add("scarf1", tails & (~below(shape, SCARF[1][1]) | disc(shape, SCARF[1], 16)), SCARF[0], "chest")
    add("scarf2", tails & (below(shape, SCARF[1][1]) | disc(shape, SCARF[1], 16)), SCARF[1], "scarf1")

    knee, ankle = disc(shape, KNEE, 39), disc(shape, ANKLE, 37)
    add("thigh", thigh_region & (~below(shape, KNEE[1]) | knee), HIP, "pelvis", source=leg_img)
    add("shin", leg & ((below(shape, KNEE[1]) & ~below(shape, ANKLE[1])) | knee | ankle), KNEE, "thigh")
    add("foot", leg & (below(shape, ANKLE[1]) | ankle), ANKLE, "shin")

    elbow, wrist = disc(shape, ELBOW, 21), disc(shape, WRIST, 19)
    add("upper_arm", arm & (~below(shape, ELBOW[1]) | elbow), ARM_SHOULDER, "chest", attach=SHOULDER)
    add("forearm", arm & ((below(shape, ELBOW[1]) & ~below(shape, WRIST[1])) | elbow | wrist), ELBOW, "upper_arm")
    add("hand", arm & (below(shape, WRIST[1]) | wrist), WRIST, "forearm")

    rig = dict(
        parts=parts,
        # back to front; a "far_" prefix reuses the same image, drawn darker behind the body
        draw_order=["far_upper_arm", "far_forearm", "far_hand", "far_thigh", "far_shin", "far_foot",
                    "pony3", "pony2", "pony1", "head", "chest", "scarf2", "scarf1",
                    "thigh", "shin", "foot", "pelvis", "upper_arm", "forearm", "hand"],
        joints=dict(hip=HIP, knee=KNEE, ankle=ANKLE, shoulder=SHOULDER, arm_shoulder=ARM_SHOULDER,
                    elbow=ELBOW, wrist=WRIST, waist=WAIST, neck=NECK),
        ground_y=1115,
    )
    with open(os.path.join(OUT, "rig.json"), "w") as f:
        json.dump(rig, f, indent=1)
    print("wrote", len(parts), "parts")


if __name__ == "__main__":
    main()
