# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy"]
# ///
"""Slice a four-pose idle whose first neutral pose matches the approved reference."""
import argparse
import re
from pathlib import Path

import numpy as np
from PIL import Image

from clean_ref import keyed_grid


def runs(projection, minimum):
    edges = np.flatnonzero(np.diff(np.r_[False, projection, False]))
    return [(int(a), int(b)) for a, b in edges.reshape(-1, 2) if b - a >= minimum]


def slice_sheet(image, reference):
    pixels = np.array(image.convert("RGBA"))
    r, g, b, a = pixels.transpose(2, 0, 1)
    mask = (a >= 128) & ~((r >= 190) & (b >= 190) & (g <= 110))
    # A detached sparkle below the boots must not set the baseline.
    bands = runs(mask.sum(axis=1) >= 3, 2)
    if not bands:
        raise ValueError("Empty sheet")
    top, end = max(bands, key=lambda band: band[1] - band[0])
    mask[:top] = mask[end:] = False
    columns = runs(mask.sum(axis=0) >= 3, max(3, (end - top) // 5))
    if len(columns) != 4:
        raise ValueError(f"Expected four silhouettes separated by matte, found {columns}")

    # One pitch for the whole cycle. Never stretch the high/low poses to equal height.
    x0, x1 = columns[0]
    rows = np.flatnonzero(mask[:, x0:x1].any(axis=1))
    left, up, right, down = reference.getbbox()
    pitch_y = (rows[-1] + 1 - rows[0]) / (down - up)
    pitch_x = (x1 - x0) / (right - left)
    if not 0.9 < pitch_x / pitch_y < 1.1:
        raise ValueError("First pose does not match reference proportions")
    # Height is independent of weapon reach. Use it for both axes.
    pitch = pitch_y
    print("Source columns", columns, "pitch", round(pitch, 3))
    frames = []
    for start, stop in columns:
        body = mask[:, start:stop]
        bottom = np.flatnonzero(body.any(axis=1))[-1] + 1
        feet = np.flatnonzero(body[bottom - round(5 * pitch):bottom].any(axis=0))
        # Use neutral stance width even when a bent ankle changes the outline.
        if not frames:
            width = round((feet[-1] + 1 - feet[0]) / pitch)
        origin = start + feet[0] - ((64 - width) // 2) * pitch
        xs = np.floor(origin + (np.arange(64) + .5) * pitch).astype(int)
        ys = np.floor(bottom + (np.arange(64) - 58.5) * pitch).astype(int)
        # Sample the core of each texel, avoiding boundary blends and neighbouring poses.
        radius = int(pitch / 5)
        samples = []
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                x, y = xs + dx, ys + dy
                patch = pixels[y.clip(0, len(mask)-1)[:, None], x.clip(start, stop-1)]
                patch[:, (x < start) | (x >= stop)] = 0
                patch[(y < top) | (y >= bottom)] = 0
                samples.append(patch)
        grid = Image.fromarray(np.median(samples, axis=0).astype(np.uint8))
        frame = keyed_grid(grid)
        bounds = frame.getbbox()
        if not bounds or bounds[3] != 59 or bounds[0] == 0 or bounds[1] == 0 or bounds[2] == 64:
            raise ValueError(f"Check frame placement: {bounds}")
        # Only the two planted boots are stationary. Exclude dangling cloth between them.
        alpha = np.array(frame)[55:59, :, 3] > 0
        boots = runs(alpha.any(axis=0), 3)
        if len(boots) != 2:
            raise ValueError(f"Expected two planted feet, found {boots}")
        if not frames:
            anchors = boots
        else:
            for (x, end_x), (base, end_base) in zip(boots, anchors):
                if max(abs(x - base), abs(end_x - end_base)) > 2:
                    raise ValueError("Footprint changed too far for a planted idle")
                box = (min(x, base), 55, max(end_x, end_base), 59)
                frame.paste(frames[0].crop(box), box)
        print("Frame", len(frames) + 1, frame.getbbox(), "boots", anchors)
        frames.append(frame)
    return frames


def export(frames, target, name):
    strip = Image.new("RGBA", (256, 64))
    for i, frame in enumerate(frames):
        strip.paste(frame, (64 * i, 0))
    slate = Image.new("RGB", strip.size, "#303d50")
    slate.paste(strip, mask=strip.getchannel("A"))
    # One shared palette without dithering avoids introducing GIF-only shimmer.
    palette = slate.quantize(colors=256, dither=Image.Dither.NONE)
    preview = [palette.crop((x, 0, x + 64, 64)).resize((320, 320), Image.Resampling.NEAREST)
               for x in range(0, 256, 64)]
    if target.resolve() != target or "raw" in target.parts:
        raise ValueError("Unsafe processed directory")
    target.mkdir(exist_ok=True)
    png = target / f"{name}_strip_64.png"
    gif = target / f"{name}_preview_5x.gif"
    slow = target / f"{name}_preview_5x_4fps.gif"
    fast = target / f"{name}_preview_5x_6fps.gif"
    for path in (png, gif, slow, fast):
        if path.is_symlink() or (path.exists() and path.stat().st_nlink > 1):
            raise ValueError(f"Refusing linked output {path}")
    strip.save(png)
    for path, timing in [(gif, 200), (slow, 250), (fast, [170, 160, 170, 170])]:
        preview[0].save(path, save_all=True, append_images=preview[1:], duration=timing,
                        loop=0, optimize=False, disposal=1)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sheet", type=Path)
    args = parser.parse_args()
    source = args.sheet.resolve(strict=True)
    match = re.fullmatch(r"([a-z0-9_]+)_idle_(NE|SW)_1x4_v[0-9]+[.]png", source.name)
    if not match or source.parent.name != "raw":
        parser.error("Expected raw/<id>_idle_<NE|SW>_1x4_vNNN.png")
    target = source.parent.parent / "processed"
    with Image.open(source) as sheet, Image.open(target / f"{match[1]}_ref1_v001_64.png") as ref:
        export(slice_sheet(sheet, ref), target, f"{match[1]}_idle_{match[2]}")
