# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "opencv-python-headless"]
# ///
"""Native-scale environment extraction. Run from any directory with Python or uv run."""
import argparse
from dataclasses import dataclass
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

REPO = Path(__file__).resolve().parents[2]
ROOT = REPO / "art/environments"
QA = ROOT / "_qa"
PAD = 3
SLATE = "#2E3540"


@dataclass(frozen=True)
class Sheet:
    stem: str
    rows: int
    folder: str
    category: str
    names: str = ""

    @property
    def ids(self):
        return self.names.split() or [self.stem]

    @property
    def group(self):
        return "templates" if self.stem.startswith("env_base") else "env_001"

    @property
    def layer(self):
        return {"base_plinth": "BasePlinth", "full_shell": "BasePlinth",
                "ground_overlay": "GroundOverlays", "critter": "AmbientCritters"}.get(
                    self.category, "YSortWorld")

    @property
    def mode(self):
        return "chroma_star_safe" if self.folder == "props_flora" else "corner_auto"


SHEETS = [
    Sheet("env_base_plinth_cobble_v001", 1, "", "base_plinth"),
    Sheet("env_base_connectors_v001", 2, "connectors", "ground_overlay",
          "path_dirt_ne_sw path_cobble_ne_sw threshold_stone_nw_se "
          "patch_grass_dirt_corner strip_grass_wildflower_nw_se patch_cobble_to_grass_l"),
    Sheet("env_001_plinth_v001", 1, "", "full_shell"),
    Sheet("env_001_arch_v001", 1, "arch", "arch",
          "cottage_1story_nw_se archway_stone_nw_se tree_oak_round"),
    Sheet("env_001_arch_tall_corner_v001", 1, "arch", "arch",
          "house_2story_se bastion_corner_north shed_firewood_annex"),
    Sheet("env_001_village_landmarks_v001", 1, "landmarks", "landmark",
          "well_stone_village market_stall_nw_se handcart_wooden_2wheel"),
    Sheet("env_001_props_flora_v001", 3, "props_flora", "prop",
          "bush_leafy wildflower_tuft ivy_vine_drape crate_wooden_iso barrel_wooden_bronze "
          "flower_pot_terracotta rocks_moss_cluster fence_wood_ne_sw lantern_stone_post"),
    Sheet("env_001_accents_2x2_v001", 2, "accents", "accent",
          "fence_wood_nw_se hedge_trimmed_sw_ne signpost_crossroads column_stump_moss"),
    Sheet("env_001_critters_v001", 1, "critters", "critter",
          "sparrow_perch sparrow_flap_a sparrow_flap_b squirrel_sit cat_sleep_ginger"),
]


def resolve(sheet):
    # The original village batch is nested under templates on this workstation.
    dirs = [ROOT / sheet.group / "raw"]
    if sheet.group == "env_001":
        dirs.append(ROOT / "templates/env_001/raw")
    matches = [p for d in dirs if d.is_dir() for p in d.iterdir()
               if p.stem == sheet.stem and p.suffix.lower() in {".png", ".webp", ".jpg", ".jpeg"}]
    if len(matches) != 1:
        raise ValueError(f"{sheet.stem}: expected one raw file, found {matches}")
    path = matches[0]
    with Image.open(path) as im:
        print(f"Input {path.relative_to(REPO)}  {im.format} {im.width}x{im.height}")
        im.verify()
    return path


def labels(mask, connectivity=8):
    # Same eight-neighbor grouping as clean_ref.components used by slice_action,
    # using a dense label map instead of one Python tuple per source pixel.
    _, lab, stats, _ = cv2.connectedComponentsWithStats(mask.astype(np.uint8),
                                                       connectivity=connectivity)
    return lab, stats


def adjacent(mask):
    return cv2.dilate(mask.astype(np.uint8), np.ones((3, 3), np.uint8)) != 0


def star_mask(rgb, mode):
    h, w = rgb.shape[:2]
    x0, y0 = int(np.ceil(.76*w)), int(np.ceil(.76*h))
    r, g, b = rgb[y0:, x0:].astype(np.int16).transpose(2, 0, 1)
    # Separate the pale star from saturated matte, neutral stone and dark ink.
    pale = (np.minimum(r, b) >= 205) & (np.abs(r-b) <= 42) & (g >= 50)
    pale &= (np.minimum(r, b)-g >= 40) & ((r + 2*g + b) >= 548)
    dark = np.maximum.reduce([r, g, b]) < 90
    if mode == "corner_auto":
        # A shed can graze the top ray. Exclude every ink neighbor before testing shape.
        pale &= ~adjacent(dark)
    lab, stats = labels(pale)
    candidates = []
    for i, (x, y, width, height, area) in enumerate(stats[1:], 1):
        if area < 40 or not .7 <= width/height <= 1.4 or not .18 <= area/(width*height) <= .6:
            continue
        shape = lab[y:y+height, x:x+width] == i
        # The two long central axes and short diagonals distinguish the four points.
        if min(shape.sum(0).max()/height, shape.sum(1).max()/width) < .8:
            continue
        component = lab == i
        if mode == "corner_auto" and (adjacent(component) & dark).any():
            continue
        candidates.append(component)
    if len(candidates) > 1:
        raise ValueError("Ambiguous corner sparkle")
    mask = np.zeros((h, w), bool)
    if candidates:
        selected = candidates[0]
        if mode == "chroma_star_safe":
            selected &= pale & ~dark
        mask[y0:, x0:] = selected
    return mask


def key_sheet(rgba, mode, jpeg):
    rgb = rgba[:, :, :3]
    star = star_mask(rgb, mode)
    r, g, b = rgb.astype(np.int16).transpose(2, 0, 1)
    low = np.minimum(r, b)
    excess = low - g
    # Global magenta key, including negative spaces disconnected from the border.
    key = (low > (112 if jpeg else 118)) & (excess > (55 if jpeg else 65))
    key &= (np.abs(r-b) < (94 if jpeg else 85)) & (g < 154)
    keep = (rgba[:, :, 3] > 0) & ~(star | key)
    # Mirror slice_action's paired red/blue excess correction on matte neighbors only.
    # Chroma bleed in the supplied PNGs can span several native pixels.
    # Walk only uninterrupted magenta-dominant pixels connected to keyed matte.
    fringe = keep & (excess > 14) & (np.abs(r-b) < 88)
    edge = fringe & adjacent(key)
    for _ in range(5 if mode == 'chroma_star_safe' else 3):
        edge |= fringe & adjacent(edge)
    before = rgba.copy()
    # In matte-contaminated pixels red and blue are lifted and green is
    # depressed. Correct chroma only; do not sample or blur neighboring colors.
    # Preserve the native red-blue difference on warm dirt / wooden edges.
    lift = np.minimum(excess[edge] // 2, 44)
    red, green, blue = r[edge], g[edge], b[edge]
    restored = green + lift
    warm = np.clip(red-blue, 0, 88)
    # A green-dominant neighborhood distinguishes a leaf edge from pinkish clay.
    foliage = cv2.dilate(((g > r-8) & (g > b+14)).astype(np.uint8),
                         np.ones((7, 7), np.uint8))[edge] > 0
    delta = np.where(foliage, warm//6, warm//2)
    rgba[:, :, 0][edge] = np.clip(restored + delta, 0, 255)
    rgba[:, :, 1][edge] = restored
    rgba[:, :, 2][edge] = np.clip(restored - (warm-delta), 0, 255)
    rgba[~keep] = 0
    protected = ((r >= b + 40) & (g >= b - 5)) | (g >= low) | ((r == 38) & (g == 27) & (b == 26))
    if np.any((before != rgba).any(2) & protected & (before[:, :, 3] > 0)):
        raise ValueError("Unexpected edit to protected color")
    return keep, star


def group(keep, radius, sheet):
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (radius*2+1,)*2)
    dilated = cv2.dilate(keep.astype(np.uint8), kernel)
    lab, stats = labels(dilated)
    lab[~keep] = 0
    n = len(stats) - 1
    if n != len(sheet.ids):
        raise ValueError(f"{sheet.stem}: {n} groups, expected {len(sheet.ids)}; check --merge-radius")
    # Compute tight bounds on original pixels. Group each row by the rank of its
    # vertical midpoint, then order by horizontal midpoint within that row.
    boxes = []
    for i, (x, y, w, h, _) in enumerate(stats[1:], 1):
        x, y, w, h = map(int, (x, y, w, h))
        dx, dy, w, h = cv2.boundingRect((lab[y:y+h, x:x+w] == i).astype(np.uint8))
        x, y = x+dx, y+dy
        boxes.append((y+h/2, x+w/2, i, [x, y, x+w, y+h]))
    boxes.sort()
    cols = n // sheet.rows
    ordered = [item for j in range(0, n, cols)
               for item in sorted(boxes[j:j+cols], key=lambda box: box[1])]
    return lab, ordered


def count_holes(lab):
    # Four-connected backdrop complements eight-connected artwork. Count enclosed
    # regions once, assigning each to the sprite immediately above its first pixel.
    bg, stats = labels(lab == 0, 4)
    outside = set(np.concatenate((bg[0], bg[-1], bg[:, 0], bg[:, -1])))
    counts = np.zeros(int(lab.max())+1, dtype=int)
    for i, (x, y, w, _, _) in enumerate(stats[1:], 1):
        if i not in outside:
            col = x + int(np.argmax(bg[y, x:x+w] == i))
            counts[lab[y-1, col]] += 1
    return counts


def residual(rgba):
    r, g, b, a = rgba.astype(np.int16).transpose(2, 0, 1)
    # Independent HSV test of exported pixels, including lighter pink fringes.
    hue = cv2.cvtColor(rgba[:, :, :3].copy(), cv2.COLOR_RGB2HSV)[:, :, 0]
    return int(((a > 0) & (hue >= 135) & (hue <= 165) &
                (np.minimum(r, b) > 120) & (np.minimum(r, b)-g > 48)).sum())


def save_json(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def process(sheet, source, radius):
    dest = ROOT / sheet.group / "processed"
    (dest / sheet.folder).mkdir(exist_ok=True, parents=True)
    with Image.open(source) as im:
        rgba = np.array(im.convert("RGBA"))
        keep, star = key_sheet(rgba, sheet.mode, im.format == "JPEG")
    lab, ordered = group(keep, radius, sheet)
    holes = count_holes(lab)
    shared = dict(expected_count=len(sheet.ids), found_count=len(ordered),
                  watermark_pixels_removed=int(star.sum()))
    records = []
    total = 0
    for name, (_, _, i, box) in zip(sheet.ids, ordered):
        x, y, right, bottom = box
        mask = lab[y:bottom, x:right] == i
        crop = rgba[y:bottom, x:right].copy()
        crop[~mask] = 0
        total += int(mask.sum())
        crop = np.pad(crop, ((PAD, PAD), (PAD, PAD), (0, 0)))
        h, w = crop.shape[:2]
        path = dest / sheet.folder / (name + ".png")
        Image.fromarray(crop).save(path)
        with Image.open(path) as saved:
            if saved.getbbox() != (PAD, PAD, w-PAD, h-PAD) or not np.array_equal(saved, crop):
                raise ValueError(f"Export mismatch: {name}")

        airborne = name in {"sparrow_flap_a", "sparrow_flap_b"}
        records.append(dict(id=name, source_file=source.relative_to(REPO).as_posix(),
                            output_path=path.relative_to(REPO).as_posix(), raw_bbox=box,
                            size=[w, h], pivot=[w/2, h/2 if airborne else h],
                            pivot_type="center" if airborne else "bottom_center",
                            category=sheet.category, recommended_layer=sheet.layer,
                            **shared, enclosed_holes_cleared=int(holes[i]),
                            residual_magenta_pixels=residual(crop)))
    if total != keep.sum():
        raise ValueError("Lost pixels in grouping")
    meta = dict(sheet_name=sheet.stem, source_file=records[0]["source_file"],
                watermark_mode=sheet.mode, padding=PAD, merge_radius=radius, **shared,
                enclosed_holes_cleared=int(holes.sum()),
                residual_magenta_pixels=sum(s["residual_magenta_pixels"] for s in records),
                sprites=records)
    save_json(dest / (sheet.stem + ".meta.json"), meta)
    return meta


def font(size, bold=False):
    face = "segoeuib.ttf" if bold else "segoeui.ttf"
    for path in [Path("C:/Windows/Fonts") / face, "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"]:
        try:
            return ImageFont.truetype(str(path), size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def contact_sheet(records):
    canvas = Image.new("RGB", (2600, 136 + 7*390), SLATE)
    draw = ImageDraw.Draw(canvas)
    title, sub, label = font(44, True), font(21), font(24, True)
    draw.text((44, 22), "Modular village   /   Sprite review", "#FAF5E9", title)
    draw.text((46, 84), "35 SPRITES     /     9 SOURCE SHEETS     /     NATIVE DIMENSIONS INCLUDE 3 PX PADDING", "#B0D5CF", sub)
    for i, item in enumerate(records):
        x, y = 260 + i%5*520, 130 + i//5*390
        with Image.open(REPO / item["output_path"]) as im:
            fit = min(450/im.width, 284/im.height)
            size = (round(im.width*fit), round(im.height*fit))
            thumb = im.resize(size, Image.Resampling.NEAREST)
            canvas.paste(thumb, (x-thumb.width//2, y+148-thumb.height//2), thumb)
        draw.text((x, y+300), item["id"], "#FAF5E9", label, anchor="mt")
        w, h = item["size"]
        draw.text((x, y+337), f"{w} × {h}   /   {item['recommended_layer']}", "#AFCCC9", sub, anchor="mt")
    canvas.save(QA / "env_modular_contact_sheet_dark.png")


# Native source windows, not scaled export coordinates. The first spans both
# the whole base and the watermark. No reconstruction of original art.
DETAILS = [
    ("lantern_stone_post", 1576, 1752, 440, 264, "Lantern base and corner sparkle"),
    ("env_001_plinth_v001", 672, 191, 216, 164, "Open roof and ladder"),
    ("ivy_vine_drape", 1560, 283, 216, 164, "Ivy and leaf gaps"),
    ("archway_stone_nw_se", 565, 293, 216, 164, "Stone arch opening"),
    ("well_stone_village", 140, 274, 216, 164, "Well frame and bucket"),
    ("handcart_wooden_2wheel", 1060, 356, 216, 164, "Cart wheel spokes"),
    ("shed_firewood_annex", 1108, 514, 216, 164, "Shed edge beside the sparkle"),
    ("rocks_moss_cluster", 303, 1699, 216, 164, "Loose stones below moss cluster"),
    ("patch_grass_dirt_corner", 68, 595, 216, 164, "Dirt crumbs below grass"),
]


def detail_sheet(records):
    by_id = {s["id"]: s for s in records}
    canvas = Image.new("RGB", (3648, 4590), "#192129")
    draw = ImageDraw.Draw(canvas)
    title, label, sub = font(54, True), font(36, True), font(27, True)
    draw.text((40, 20), "Edge inspection    /    4× nearest-neighbor", "#FAF5E9", title)
    for i, (name, x, y, w, h, caption) in enumerate(DETAILS):
        item = by_id[name]
        with Image.open(REPO / item["source_file"]) as src:
            before = src.crop((x, y, x+w, y+h)).convert("RGB")
        after = Image.new("RGB", (w, h), SLATE)
        x0, y0 = item["raw_bbox"][:2]
        with Image.open(REPO / item["output_path"]) as sprite:
            after.paste(sprite, (x0-PAD-x, y0-PAD-y), sprite)
        col = 0 if not i else (i-1)%2
        sx = 40 + col*1824
        sy = 118 if not i else 1320 + (i-1)//2*815
        draw.text((sx, sy), caption, "#F9F2DF", label)
        for j, view in enumerate([before, after]):
            ox = sx + (4*w+24)*j
            draw.text((ox, sy+57), ["BEFORE", "AFTER"][j], "#A7DAD0", sub)
            canvas.paste(view.resize((4*w, 4*h), Image.Resampling.NEAREST), (ox, sy+103))
    canvas.save(QA / "qa_zoom_details.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--merge-radius", type=int, default=8, choices=range(0, 33), metavar="PX")
    args = parser.parse_args()
    sources = [resolve(s) for s in SHEETS]
    results = [process(s, p, args.merge_radius) for s, p in zip(SHEETS, sources)]
    print(f"{'Sheet':35}  Found/expected   Holes   Star px   Residual by sprite (row-major)")
    all_sprites = []
    for result in results:
        entries = result["sprites"]
        all_sprites.extend(entries)
        print(f"{result['sheet_name']:35}  {result['found_count']:5}/{result['expected_count']:<8}"
              f" {result['enclosed_holes_cleared']:5} {result['watermark_pixels_removed']:9}   "
              + " ".join(str(s["residual_magenta_pixels"]) for s in entries))
    if len({s["id"] for s in all_sprites}) != 35:
        raise ValueError("Expected 35 distinct sprites")
    for group in ["templates", "env_001"]:
        sheets = [r for sh, r in zip(SHEETS, results) if sh.group == group]
        sprites = [s for r in sheets for s in r["sprites"]]
        manifest = dict(group=group, expected_count=sum(r["expected_count"] for r in sheets),
                        found_count=len(sprites), bbox_format="left,top,right,bottom (exclusive end)",
                        counter_scope="expected_count, found_count and watermark_pixels_removed are sheet totals; holes and residuals are per sprite",
                        sprites=sprites)
        save_json(ROOT / group / "processed" / f"{group}_manifest.json", manifest)
    QA.mkdir(exist_ok=True)
    contact_sheet(all_sprites)
    detail_sheet(all_sprites)
    print(f"Exported {len(all_sprites)} sprites")
    if any(r["residual_magenta_pixels"] or not r["watermark_pixels_removed"] for r in results):
        raise ValueError("Review residuals or missing corner watermark above")


if __name__ == "__main__":
    main()
