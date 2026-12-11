"""Shared helpers for the heroine cut-out rig tools."""
import numpy as np
from PIL import Image

SRC = "art/heroine/heroine_reference_01.png"
BG = np.array([190.0, 189.0, 189.0])


def load_keyed():
    """Reference image with the flat grey background removed (float RGBA 0..1)."""
    rgb = np.asarray(Image.open(SRC).convert("RGB")).astype(float)
    dist = np.sqrt(((rgb - BG) ** 2).sum(axis=2))
    alpha = np.clip((dist - 14.0) / 30.0, 0.0, 1.0)
    # remove the grey that bleeds into soft edges
    a = np.maximum(alpha, 1e-3)[..., None]
    col = np.clip((rgb - (1 - a) * BG) / a, 0, 255)
    return np.dstack([col / 255.0, alpha])
