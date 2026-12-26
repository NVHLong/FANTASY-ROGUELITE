# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy"]
# ///
"""Measure axis-aligned pixel runs after Godot runs capture_formations.gd."""
import json
from itertools import combinations, permutations
from pathlib import Path

import numpy as np
from PIL import Image

godot = Path(__file__).resolve().parents[1] / "godot"
project = godot / "asset-preview"
layouts = json.loads((project / ".godot/formation_layouts.json").read_text())


def runs(mask):
    rects = []
    for y, row in enumerate(mask):
        ends = np.flatnonzero(np.diff(np.r_[False, row, False]))
        rects.extend([x, y, right, y + 1] for x, right in ends.reshape(-1, 2))
    return np.array(rects)


def distance(a, b):
    # Shortest Euclidean distance between occupied pixel edges.
    d = np.maximum(a[:, None, :2] - b[:, 2:], b[:, :2] - a[:, None, 2:])
    return np.sqrt((np.maximum(d, 0) ** 2).sum(axis=2).min())


poses = {}
for name, asset in [("Hero", "hero_001_idle_NE"), ("Mob", "mob_001_idle_SW")]:
    alpha = np.array(Image.open(project / (asset + "_strip_64.png")))[:, :, 3]
    poses[name] = [runs(mask > 0) - [32, 58, 32, 58] for mask in np.hsplit(alpha, 4)]
poses["Boss"] = [np.array([[-48, -95, 48, 1]])]
for layout, data in layouts.items():
    capture = np.array(Image.open(godot / "previews" / (layout + ".png")))
    assert capture.shape == (1920, 1080, 3) and len(data) == 6
    bodies, bars = {}, {}
    for actor, (x, y, z, bx, by, frame) in data.items():
        kind = actor.rstrip("23")
        bodies[actor] = [r * z + [x, y, x, y] for r in poses[kind]]
        bx, by = round(bx), round(by)
        bars[actor] = np.array([[bx, by, bx + 140, by + 16]])
        assert (capture[by, bx:bx + 140] == [38, 27, 26]).all()
        rect = bodies[actor][frame].astype(int)
        assert np.all(np.any(capture[rect[:, 1], rect[:, 0]] != capture[0, 0], axis=1))
    # Conservative worst case, including every pairing of idle poses.
    union = {k: np.vstack(v) for k, v in bodies.items()}
    body = min((distance(union[a], union[b]), a, b) for a, b in combinations(data, 2))
    bar = min(distance(bars[a], bars[b]) for a, b in combinations(data, 2))
    other = min((distance(bars[a], union[b]), a, b) for a, b in permutations(data, 2))
    own = min(distance(bars[a], union[a]) for a in data)
    occupied = np.vstack([*union.values(), *bars.values()])
    top = occupied[:, 1].min() - 180
    bottom = 1570 - occupied[:, 3].max()
    side = min(occupied[:, 0].min(), 1080 - occupied[:, 2].max())
    print(layout, "bodies", body, "bars", bar, "other bar/body", other,
          "own bar/body", own, "HUD", top, "cards", bottom, "sides", side)
    assert min(body[0], bar, other[0], own, top, bottom, side) > 0
