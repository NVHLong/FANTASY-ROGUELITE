# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "opencv-python-headless"]
# ///
"""Standalone extractor for the 3 Hero Card Parallax assets + alpha QA sheet."""
import json
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "pipeline/processing"))
import slice_props as sp  # noqa: E402

PAD = 3
SLATE = "#2E3540"

ASSETS = [
    (
        "hero_001_card_front_sprite_v001",
        REPO / "art/characters/hero_001/raw/hero_001_card_front_sprite_v001.png",
        REPO / "art/characters/hero_001/processed/hero_001_card_front_sprite_v001.png",
    ),
    (
        "ui_hero_card_frame_hollow_v001",
        REPO / "art/ui/ui/raw/ui_hero_card_frame_hollow_v001.png",
        REPO / "art/ui/processed/ui_hero_card_frame_hollow_v001.png",
    ),
    (
        "ui_hero_card_pedestal_stone_v001",
        REPO / "art/ui/ui/raw/ui_hero_card_pedestal_stone_v001.png",
        REPO / "art/ui/processed/ui_hero_card_pedestal_stone_v001.png",
    ),
]

GODOT_ASSETS_DIR = REPO / "godot/asset-preview/hero_card/assets"
QA_DIR = REPO / "art/ui/_qa/hero_card_parallax"


def count_enclosed_holes(alpha_mask: np.ndarray) -> int:
    bg, stats = sp.labels(~alpha_mask, connectivity=4)
    outside = set(np.concatenate((bg[0], bg[-1], bg[:, 0], bg[:, -1])))
    return sum(1 for i in range(1, len(stats)) if i not in outside and stats[i, cv2.CC_STAT_AREA] >= 4)


def extract_one(name: str, src: Path, dst: Path) -> dict:
    dst.parent.mkdir(parents=True, exist_ok=True)
    with Image.open(src) as im:
        fmt = im.format
        raw_w, raw_h = im.size
        rgba = np.array(im.convert("RGBA"))
    keep, star = sp.key_sheet(rgba, "corner_auto", fmt == "JPEG")

    # Tight bounding box around kept foreground pixels
    ys, xs = np.where(keep)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop = rgba[y0:y1, x0:x1].copy()
    crop[~keep[y0:y1, x0:x1]] = 0
    crop = np.pad(crop, ((PAD, PAD), (PAD, PAD), (0, 0)))

    Image.fromarray(crop).save(dst)
    res_magenta = sp.residual(crop)
    holes = count_enclosed_holes(crop[:, :, 3] > 0)
    h, w = crop.shape[:2]

    print(
        f"{name:36}  raw={raw_w}x{raw_h} -> out={w}x{h}  "
        f"star_px={int(star.sum()):5}  enclosed_holes={holes:2}  residual_magenta={res_magenta}"
    )
    return dict(
        id=name,
        source=src.relative_to(REPO).as_posix(),
        output=dst.relative_to(REPO).as_posix(),
        raw_size=[raw_w, raw_h],
        size=[w, h],
        bbox=[x0, y0, x1, y1],
        watermark_pixels_removed=int(star.sum()),
        enclosed_holes_cleared=holes,
        residual_magenta_pixels=res_magenta,
    )


def build_window_mask(frame_path: Path, mask_path: Path) -> None:
    """Create a white-on-transparent interior window mask from the hollow frame."""
    with Image.open(frame_path) as im:
        rgba = np.array(im.convert("RGBA"))
    opaque = rgba[:, :, 3] > 128
    # Flood-fill exterior transparent region; everything NOT exterior is frame + interior
    bg, stats = sp.labels(~opaque, connectivity=4)
    outside = set(np.concatenate((bg[0], bg[-1], bg[:, 0], bg[:, -1])))
    interior = np.zeros_like(opaque, dtype=bool)
    for i in range(1, len(stats)):
        if i not in outside:
            interior |= bg == i
    # Dilate interior by 4px so backdrop tucks cleanly behind the brass bevel with zero seam
    # while staying strictly inside the outer silhouette of the frame
    filled_outer = opaque | interior
    interior_dilated = (cv2.dilate(interior.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0) & filled_outer
    mask_rgba = np.zeros_like(rgba)
    mask_rgba[interior_dilated] = [255, 255, 255, 255]
    mask_path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(mask_rgba).save(mask_path)
    print(f"Window mask saved: {mask_path.relative_to(REPO)} ({mask_rgba.shape[1]}x{mask_rgba.shape[0]})")


def build_alpha_qa(records: list[dict], out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas = Image.new("RGB", (2200, 1760), SLATE)
    draw = ImageDraw.Draw(canvas)
    f_title = sp.font(38, True)
    f_sub = sp.font(22)
    f_label = sp.font(24, True)

    draw.text((40, 24), "Hero Card Parallax  /  Alpha & Edge QA (3 Processed PNGs on #2E3540)", "#FAF5E9", f_title)
    draw.text((42, 74), "GLOBAL #FF00FF CHROMA KEY  /  GENTLE EDGE DESPILL  /  CORNER WATERMARK REMOVED  /  3 PX PAD", "#B0D5CF", f_sub)

    # Top row: 3 processed PNGs on dark #2E3540
    slot_w = 700
    for idx, rec in enumerate(records):
        cx = 50 + idx * slot_w + slot_w // 2
        with Image.open(REPO / rec["output"]) as im:
            fit = min(620 / im.width, 620 / im.height)
            sz = (max(1, round(im.width * fit)), max(1, round(im.height * fit)))
            thumb = im.resize(sz, Image.Resampling.NEAREST)
            canvas.paste(thumb, (cx - thumb.width // 2, 430 - thumb.height // 2), thumb)
        draw.text((cx, 760), rec["id"], "#FAF5E9", f_label, anchor="mt")
        w, h = rec["size"]
        draw.text(
            (cx, 795),
            f"{w}x{h}  |  holes={rec['enclosed_holes_cleared']}  |  res_magenta={rec['residual_magenta_pixels']}",
            "#AFCCC9",
            f_sub,
            anchor="mt",
        )

    # Bottom row: 4x zoom crops (Frame top-left corner, Frame bottom-right corner, Hero sword/outline, Hero boots)
    draw.text((40, 860), "4x Nearest-Neighbor Edge & Corner Filigree Inspection", "#F9F2DF", sp.font(30, True))
    frame_im = Image.open(REPO / records[1]["output"]).convert("RGBA")
    hero_im = Image.open(REPO / records[0]["output"]).convert("RGBA")
    fw, fh = frame_im.size
    hw, hh = hero_im.size

    crops = [
        ("Frame Top-Left Filigree (4x)", frame_im.crop((0, 0, min(160, fw), min(160, fh)))),
        ("Frame Bottom-Right Filigree (4x)", frame_im.crop((max(0, fw - 160), max(0, fh - 160), fw, fh))),
        ("Hero Sword & Outline (4x)", hero_im.crop((max(0, hw - 170), max(0, int(hh * 0.25)), hw, min(hh, int(hh * 0.25) + 170)))),
        ("Hero Hair & Shield Edge (4x)", hero_im.crop((0, max(0, int(hh * 0.2)), min(170, hw), min(hh, int(hh * 0.2) + 170)))),
    ]
    for i, (caption, crop_im) in enumerate(crops):
        bx = 40 + i * 535
        by = 920
        draw.text((bx, by), caption, "#B0D5CF", f_sub)
        patch = Image.new("RGB", crop_im.size, SLATE)
        patch.paste(crop_im, (0, 0), crop_im)
        zoomed = patch.resize((crop_im.width * 4, crop_im.height * 4), Image.Resampling.NEAREST)
        zoomed = zoomed.crop((0, 0, min(500, zoomed.width), min(760, zoomed.height)))
        canvas.paste(zoomed, (bx, by + 36))
        draw.rectangle((bx, by + 36, bx + zoomed.width, by + 36 + zoomed.height), outline="#5A6678", width=2)

    canvas.save(out_path)
    print(f"Alpha QA saved: {out_path.relative_to(REPO)}")


def main() -> None:
    GODOT_ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    records = []
    for name, src, dst in ASSETS:
        rec = extract_one(name, src, dst)
        shutil.copy2(dst, GODOT_ASSETS_DIR / dst.name)
        records.append(rec)

    build_window_mask(
        REPO / "art/ui/processed/ui_hero_card_frame_hollow_v001.png",
        GODOT_ASSETS_DIR / "ui_hero_card_window_mask.png",
    )
    build_alpha_qa(records, QA_DIR / "frame_and_sprite_alpha_qa.png")

    (QA_DIR / "extract_report.json").write_text(json.dumps(records, indent=2) + "\n", encoding="utf-8")
    if any(r["residual_magenta_pixels"] > 0 for r in records):
        raise SystemExit("WARNING: residual magenta pixels detected!")


if __name__ == "__main__":
    main()
