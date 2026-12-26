# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy"]
# ///
"""Slice four horizontal action poses. All poses share one source-pixel pitch."""
import argparse
from pathlib import Path
import re

import numpy as np
from PIL import Image

from clean_ref import components, keyed_grid


FOOT_Y = 58


def segment(pixels):
    r, g, b, a = pixels.transpose(2, 0, 1)
    mask = (a >= 128) & ~((r >= 190) & (b >= 190) & (g <= 110))
    # Sword tips can share columns with the next cape. Isolate in 2D before
    # projecting onto x, discarding small islands including detached sparkles.
    islands = sorted(components(mask), key=len, reverse=True)
    if len(islands) < 4 or len(islands[3]) < len(islands[0]) * .2:
        raise ValueError("Expected four distinct connected action poses")
    poses = []
    for island in islands[:4]:
        y, x = np.asarray(island).T
        left, right = int(x.min()), int(x.max()) + 1
        body = np.zeros((len(mask), right - left), dtype=bool)
        body[y, x - left] = True
        pose = pixels[:, left:right].copy()
        pose[~body] = 0
        poses.append((left, body, pose))
    return sorted(poses, key=lambda item: item[0])


def front_boot(body, bottom, pitch, east):
    # The toe of a raised heel can extend lower than the forward sole.
    # Exclude weapons that don't reach the two lowest logical rows.
    band = body[max(0, bottom - round(4 * pitch)):bottom]
    contacts = []
    for island in components(band):
        y, x = np.asarray(island).T
        if y.max() + 1 < len(band) - 2 * pitch or len(x) < pitch ** 2:
            continue
        row = y.max() + 1 - max(1, round(pitch * .5))
        sole = x[y == row]
        if len(sole):
            contacts.append((sole.min() + sole.max() + 1) / 2)
    if not contacts:
        raise ValueError("No planted foot detected")
    return max(contacts) if east else min(contacts)


def despill_edges(frame, reference):
    """Limit edge-only purple contamination to the reference palette's range."""
    def excess(rgb):
        return np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]

    ref = np.array(reference.convert("RGBA"), dtype=np.int16)
    limit = max(8, int(excess(ref)[ref[..., 3] > 0].max()))
    rgba = np.array(frame, dtype=np.int16)
    mask = rgba[..., 3] > 0
    inside = np.lib.stride_tricks.sliding_window_view(np.pad(mask, 1), (3, 3)).all((2, 3))
    spill = excess(rgba)
    edge = mask & ~inside & (spill > limit)
    # Restore dark contour colors from the actual reference outline.
    dark = edge & (rgba[..., 1] <= 27)
    opaque = ref[ref[..., 3] == 255, :3]
    ink = opaque[opaque.max(axis=1) <= 55]
    if len(ink):
        rgba[dark, :3] = np.median(ink, axis=0)
        edge &= ~dark
    for channel in (0, 2):
        rgba[edge, channel] -= spill[edge] - 8
    return Image.fromarray(rgba.astype(np.uint8))


def slice_action(image, reference, east=True, pitch=None, front_x=None):
    isolated = segment(np.array(image.convert("RGBA")))
    # The final recovery is the standing reference pose; use its height
    # independently of sword reach. Never normalize individual frames.
    _, neutral, _ = isolated[-1]
    left, top, right, bottom = reference.getbbox()
    height = np.ptp(np.where(neutral)[0]) + 1
    pitch = pitch or height / (bottom - top)
    if pitch < 1:
        raise ValueError("Invalid pitch")
    alpha = np.array(reference.convert("RGBA"))[:, :, 3] > 0
    feet = np.flatnonzero(alpha[54:59].any(axis=0))
    offset = front_boot(alpha, FOOT_Y + 1, 1, east) - (feet[0] + feet[-1] + 1) / 2
    poses = []
    reach = 0
    for source_x, body, pixels in isolated:
        bottom = np.flatnonzero(body.any(axis=1))[-1] + 1
        front = front_boot(body, bottom, pitch, east)
        # Explicit landmark for a foot occluded by a ground-level weapon.
        if front_x and front_x[len(poses)] >= 0:
            front = front_x[len(poses)] - source_x
        center = front - offset * pitch
        reach = max(reach, center / pitch, (body.shape[1] - center) / pitch)
        poses.append((body, pixels, center, bottom))
        print("Source columns", source_x, source_x + body.shape[1], "front", front + source_x)
    pad = int(np.ceil(reach)) + 2
    frames = []
    print("Shared pitch", round(pitch, 4))
    for body, pixels, center, bottom in poses:
        start, end = 0, body.shape[1]
        top = np.flatnonzero(body.any(axis=1))[0]
        if (bottom - top) / pitch > FOOT_Y + 1:
            raise ValueError("Pose too tall for this foot anchor; refusing to crop")
        xs = np.floor(center + (np.arange(-pad, pad) + .5) * pitch).astype(int)
        ys = np.floor(bottom + (np.arange(64) - FOOT_Y - .5) * pitch).astype(int)
        samples = []
        radius = int(pitch / 5)
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                x, y = xs + dx, ys + dy
                patch = pixels[y.clip(0, len(body)-1)[:, None], x.clip(start, end-1)]
                patch[:, (x < start) | (x >= end)] = 0
                patch[(y < top) | (y >= bottom)] = 0
                samples.append(patch)
        frame = keyed_grid(Image.fromarray(np.median(samples, axis=0).astype(np.uint8)), 3)
        if frame.getbbox()[3] != FOOT_Y + 1:
            raise ValueError("Missing ground contact")
        frames.append(despill_edges(frame, reference))
    extent = max(max(pad - f.getbbox()[0], f.getbbox()[2] - pad) for f in frames)
    width = max(64, 16 * ((extent + 8) // 8))
    # Reuse spare space opposite the blade before widening the entire sheet.
    lo = min(f.getbbox()[0] for f in frames)
    hi = max(f.getbbox()[2] for f in frames)
    if hi - lo <= 64:
        width = 64
    margin = min(1, (width - (hi - lo)) // 2)
    start_x = min(lo - margin, max(hi + margin - width, pad - width // 2))
    print("Origin correction", start_x + width // 2 - pad)
    cells = []
    for i, frame in enumerate(frames, 1):
        cell = frame.crop((start_x, 0, start_x + width, 64))
        print("Frame", i, "cell", cell.size, "bounds", cell.getbbox())
        cells.append(cell)
    return cells


def export(cells, target, name):
    width = cells[0].width
    strip = Image.new("RGBA", (4 * width, 64))
    for i, cell in enumerate(cells):
        strip.paste(cell, (width * i, 0))
    floor = Image.new("RGB", strip.size, "#b9b280")
    floor.paste(strip, mask=strip.getchannel("A"))
    palette = floor.quantize(256, dither=Image.Dither.NONE)
    preview = [palette.crop((x, 0, x+width, 64)).resize((width*5, 320), Image.Resampling.NEAREST)
               for x in range(0, strip.width, width)]
    if target.resolve() != target or "raw" in target.parts:
        raise ValueError("Unsafe output folder")
    target.mkdir(exist_ok=True)
    png = target / f"{name}_strip.png"
    weighted = target / f"{name}_preview_5x.gif"
    equal = target / f"{name}_preview_5x_10fps.gif"
    for path in (png, weighted, equal):
        if path.is_symlink() or (path.exists() and path.stat().st_nlink > 1):
            raise ValueError(f"Refusing linked output {path}")
    strip.save(png)
    for path, durations in [(weighted, [140, 80, 120, 100]), (equal, 100)]:
        preview[0].save(path, save_all=True, append_images=preview[1:], duration=durations,
                        loop=0, optimize=False, disposal=1)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sheet", type=Path)
    parser.add_argument("--pitch", type=float, help="Override shared pitch in source pixels")
    parser.add_argument("--stage", action="store_true", help="Copy the PNG into the Godot preview project")
    parser.add_argument("--front-x", nargs=4, type=float, help="Source front boot x per pose, -1 for automatic")
    args = parser.parse_args()
    src = args.sheet.resolve(strict=True)
    match = re.fullmatch(r"([a-z0-9_]+)_([a-z0-9]+)_(NE|SW)(?:_1x4)?(?:_v[0-9]+)?[.](?:png|jpg|jpeg)", src.name)
    if not match or src.parent.name != "raw" or match[2] == "idle":
        parser.error("Expected raw/<id>_<action>_<NE|SW>_1x4[_vNNN].png or .jpg")
    dest = src.parent.parent / "processed"
    # In this source the blade joins the boot at ground level in the third pose.
    if src.name == "mob_001_attack_SW.png" and args.front_x is None:
        args.front_x = [-1, -1, 800.5, -1]
    with Image.open(src) as sheet, Image.open(dest / f"{match[1]}_ref1_v001_64.png") as ref:
        cells = slice_action(sheet, ref, match[3] == "NE", args.pitch, args.front_x)
        name = "_".join(match.groups())
        export(cells, dest, name)
    if args.stage:
        project = Path(__file__).resolve().parents[2] / "godot/asset-preview"
        path = project / f"{name}_strip.png"
        if path.resolve() != path or (path.exists() and path.stat().st_nlink > 1):
            raise ValueError("Refusing linked stage output")
        path.write_bytes((dest / path.name).read_bytes())
