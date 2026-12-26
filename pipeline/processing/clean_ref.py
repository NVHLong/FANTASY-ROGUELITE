# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy"]
# ///
"""Clean one square studio_64 reference without modifying the raw file."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

CELL = 64


def components(mask):
    """Eight-connected islands on the logical grid, including diagonal blade pixels."""
    pending = set(zip(*np.nonzero(mask)))
    while pending:
        queue = [pending.pop()]
        for y, x in queue:
            for row in range(y - 1, y + 2):
                for col in range(x - 1, x + 2):
                    if (row, col) in pending:
                        pending.remove((row, col))
                        queue.append((row, col))
        yield queue


def clean(image, foot_y=58, min_area=16):
    if image.width != image.height:
        raise ValueError("Expected a square single-cell reference")
    if not 0 <= foot_y < CELL or min_area < 1:
        raise ValueError("foot_y must be 0..63 and min_area must be positive")
    # Sample cell centers before filtering so area thresholds are resolution independent.
    grid = image.convert("RGBA").resize((CELL, CELL), Image.Resampling.NEAREST)
    sprite = keyed_grid(grid, min_area)
    sprite = sprite.crop(sprite.getbbox())
    top = foot_y + 1 - sprite.height
    if top < 0:
        raise ValueError("foot_y would clip the sprite")
    canvas = Image.new("RGBA", (CELL, CELL))
    canvas.paste(sprite, ((CELL - sprite.width) // 2, top))
    return canvas


def keyed_grid(grid, min_area=16):
    rgba = np.array(grid, dtype=np.int16)
    r, g, b, a = rgba.transpose(2, 0, 1)
    key = (r >= 196) & (b >= 196) & (g <= 96)
    islands = sorted(components((a >= 128) & ~key), key=len, reverse=True)
    if not islands:
        raise ValueError("No foreground after keying")
    keep = np.zeros_like(key)
    for index, island in enumerate(islands):
        if index == 0 or len(island) >= min_area:
            keep[tuple(zip(*island))] = True

    # Suppress excess red and blue together only along contaminated silhouette edges.
    inside = np.lib.stride_tricks.sliding_window_view(np.pad(keep, 1), (3, 3)).all((2, 3))
    excess = np.minimum(r, b) - g
    spill = np.where(keep & ~inside & (excess > 40), excess - 8, 0)
    r -= spill
    b -= spill
    rgba[~keep] = 0
    a[keep] = 255
    return Image.fromarray(rgba.astype(np.uint8))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("--foot-y", type=int, default=58)
    parser.add_argument("--min-area", type=int, default=16)
    parser.add_argument("--preview-scale", type=int, choices=(5, 6), default=6)
    args = parser.parse_args()
    source = args.input.resolve(strict=True)
    if source.parent.name != "raw" or source.suffix.lower() != ".png":
        parser.error("Expected a PNG directly under raw/")
    target = source.parent.parent / "processed"
    if target.resolve() != target or "raw" in target.parts:
        parser.error("Unsafe processed directory")
    with Image.open(source) as image:
        cell = clean(image, args.foot_y, args.min_area)
    target.mkdir(exist_ok=True)
    for scale in (1, args.preview_scale):
        suffix = "_64" if scale == 1 else f"_preview_{scale}x"
        path = target / (source.stem + suffix + ".png")
        if path.is_symlink() or (path.exists() and path.stat().st_nlink > 1):
            parser.error("Refusing linked output")
        cell.resize((CELL * scale,) * 2, Image.Resampling.NEAREST).save(path)
        print(path, "bounds", cell.getbbox())


if __name__ == "__main__":
    main()
