# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "opencv-python-headless"]
# ///
"""Standalone slicer for the 12 Combat UI PNGs + manifest + QA sheets."""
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

RAW_DIR = REPO / "art/ui/raw"
OUT_DIR = REPO / "art/ui/processed"
QA_DIR = REPO / "art/ui/_qa/combat_ui"
GODOT_ASSETS_DIR = REPO / "godot/asset-preview/combat_ui/assets"


def find_raw(stem: str) -> Path:
    matches = [
        p for p in RAW_DIR.iterdir()
        if p.stem == stem and p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}
    ]
    if len(matches) != 1:
        raise FileNotFoundError(f"Expected 1 raw file for {stem}, found {matches}")
    return matches[0]


def save_crop(rgba: np.ndarray, mask: np.ndarray, dst: Path) -> tuple[list[int], list[int], int]:
    ys, xs = np.where(mask)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop = rgba[y0:y1, x0:x1].copy()
    crop[~mask[y0:y1, x0:x1]] = 0
    # Gentle secondary despill for thin warm-orange/glass wisp edges touching matte
    r, g, b, a = crop.astype(np.int16).transpose(2, 0, 1)
    hue = cv2.cvtColor(crop[:, :, :3].copy(), cv2.COLOR_RGB2HSV)[:, :, 0]
    rem = (a > 0) & (hue >= 135) & (hue <= 165) & (np.minimum(r, b) > 120) & (np.minimum(r, b) - g > 48)
    if rem.any():
        # Warm-red/orange edge contaminated by magenta matte: pull blue back down to green channel
        crop[:, :, 2][rem] = np.minimum(crop[:, :, 2][rem], crop[:, :, 1][rem])
    crop = np.pad(crop, ((PAD, PAD), (PAD, PAD), (0, 0)))
    dst.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(crop).save(dst)
    h, w = crop.shape[:2]
    res = sp.residual(crop)
    return [x0, y0, x1, y1], [w, h], res


def slice_1x4(stem: str, subdir: str, names: list[str], mode: str) -> tuple[list[dict], int]:
    src = find_raw(stem)
    with Image.open(src) as im:
        fmt = im.format
        rgba = np.array(im.convert("RGBA"))
    keep, star = sp.key_sheet(rgba, mode, fmt == "JPEG")
    # Group into 4 columns cleanly via connected components with gentle horizontal/vertical merge
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17))
    dilated = cv2.dilate(keep.astype(np.uint8), kernel)
    lab, stats = sp.labels(dilated)
    lab[~keep] = 0
    # Filter tiny stray specks if any, keep 4 largest components sorted left->right
    comps = []
    for i in range(1, len(stats)):
        area = int((lab == i).sum())
        if area < 50:
            continue
        ys, xs = np.where(lab == i)
        comps.append((float(xs.mean()), i))
    comps.sort(key=lambda t: t[0])
    if len(comps) != 4:
        raise ValueError(f"{stem}: expected 4 components, found {len(comps)}")

    records = []
    for name, (_, cid) in zip(names, comps):
        mask = lab == cid
        dst = OUT_DIR / subdir / f"{name}.png"
        bbox, size, res = save_crop(rgba, mask, dst)
        print(f"  {name:24}  size={size[0]}x{size[1]:<4}  res_magenta={res}")
        records.append(dict(
            id=name,
            source_file=src.relative_to(REPO).as_posix(),
            output_path=dst.relative_to(REPO).as_posix(),
            raw_bbox=bbox,
            size=size,
            residual_magenta_pixels=res,
        ))
    return records, int(star.sum())


def slice_icons_2x2(stem: str, subdir: str, names: list[str]) -> tuple[list[dict], int]:
    src = find_raw(stem)
    with Image.open(src) as im:
        fmt = im.format
        rgba = np.array(im.convert("RGBA"))
    keep, star = sp.key_sheet(rgba, "corner_auto", fmt == "JPEG")
    h, w = keep.shape
    mx, my = w // 2, h // 2
    quads = [
        (slice(0, my), slice(0, mx)),  # TL: icon_sword_strike
        (slice(0, my), slice(mx, w)),  # TR: icon_greatsword_heavy
        (slice(my, h), slice(0, mx)),  # BL: icon_shield_guard
        (slice(my, h), slice(mx, w)),  # BR: icon_flask_heal
    ]
    records = []
    for name, (sy, sx) in zip(names, quads):
        qmask = np.zeros_like(keep, dtype=bool)
        qmask[sy, sx] = keep[sy, sx]
        dst = OUT_DIR / subdir / f"{name}.png"
        bbox, size, res = save_crop(rgba, qmask, dst)
        print(f"  {name:24}  size={size[0]}x{size[1]:<4}  res_magenta={res}")
        records.append(dict(
            id=name,
            source_file=src.relative_to(REPO).as_posix(),
            output_path=dst.relative_to(REPO).as_posix(),
            raw_bbox=bbox,
            size=size,
            residual_magenta_pixels=res,
        ))
    return records, int(star.sum())


def build_contact_sheet(records: list[dict], out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas = Image.new("RGB", (2080, 1480), SLATE)
    draw = ImageDraw.Draw(canvas)
    f_title = sp.font(38, True)
    f_sub = sp.font(21)
    f_lbl = sp.font(22, True)
    draw.text((40, 24), "Combat UI Pack  /  12 Sliced PNGs on #2E3540", "#FAF5E9", f_title)
    draw.text((42, 74), "3 SOURCE SHEETS  /  NATIVE RESOLUTION + 3 PX PAD  /  GLOBAL CHROMA KEY + EDGE DESPILL", "#B0D5CF", f_sub)

    for i, rec in enumerate(records):
        col = i % 4
        row = i // 4
        cx = 260 + col * 520
        cy = 310 + row * 440
        with Image.open(REPO / rec["output_path"]) as im:
            fit = min(420 / im.width, 320 / im.height)
            sz = (max(1, round(im.width * fit)), max(1, round(im.height * fit)))
            thumb = im.resize(sz, Image.Resampling.NEAREST)
            canvas.paste(thumb, (cx - thumb.width // 2, cy - thumb.height // 2), thumb)
        draw.text((cx, cy + 178), rec["id"], "#FAF5E9", f_lbl, anchor="mt")
        w, h = rec["size"]
        draw.text((cx, cy + 208), f"{w}x{h}  |  res_magenta={rec['residual_magenta_pixels']}", "#AFCCC9", f_sub, anchor="mt")

    canvas.save(out_path)
    print(f"Contact sheet saved: {out_path.relative_to(REPO)}")


def build_zoom_details(records: list[dict], out_path: Path) -> None:
    by_id = {r["id"]: r for r in records}
    # 4 before/after 4x nearest-neighbor inspection panels
    panels = []

    # 1. frame_skill_teal bottom border above removed sparkle watermark
    r_ft = by_id["frame_skill_teal"]
    x0, y0, x1, y1 = r_ft["raw_bbox"]
    panels.append(("frame_skill_teal — bottom border & removed sparkle (4x)", r_ft, max(0, x1 - 150), max(0, y1 - 80), 170, 150))

    # 2. icon_flask_heal glass neck + both detached sparkles
    r_fl = by_id["icon_flask_heal"]
    fx0, fy0, fx1, fy1 = r_fl["raw_bbox"]
    panels.append(("icon_flask_heal — glass neck & both detached sparkles (4x)", r_fl, max(0, fx0 - 8), max(0, fy0 - 8), min(210, fx1 - fx0 + 16), min(165, fy1 - fy0 + 16)))

    # 3. icon_sword_strike blade glint
    r_sw = by_id["icon_sword_strike"]
    sx0, sy0, sx1, sy1 = r_sw["raw_bbox"]
    panels.append(("icon_sword_strike — detached white blade glint (4x)", r_sw, max(0, sx1 - 155), max(0, sy0 - 8), 165, 145))

    # 4. icon_greatsword_heavy amber slash arc
    r_gs = by_id["icon_greatsword_heavy"]
    gx0, gy0, gx1, gy1 = r_gs["raw_bbox"]
    panels.append(("icon_greatsword_heavy — detached amber slash arc (4x)", r_gs, max(0, gx0 - 8), max(0, gy0 - 8), 195, 150))

    canvas = Image.new("RGB", (2160, 2900), "#192129")
    draw = ImageDraw.Draw(canvas)
    draw.text((40, 24), "Combat UI Edge & Floating-Detail Inspection  /  4x Nearest-Neighbor", "#FAF5E9", sp.font(40, True))
    f_cap = sp.font(26, True)
    f_sub = sp.font(20)

    y_cur = 100
    for caption, rec, cx, cy, cw, ch in panels:
        draw.text((40, y_cur), caption, "#F9F2DF", f_cap)
        with Image.open(REPO / rec["source_file"]) as src_im:
            cw = min(cw, src_im.width - cx)
            ch = min(ch, src_im.height - cy)
            before = src_im.crop((cx, cy, cx + cw, cy + ch)).convert("RGB")
        after = Image.new("RGB", (cw, ch), SLATE)
        bx0, by0 = rec["raw_bbox"][:2]
        with Image.open(REPO / rec["output_path"]) as sp_im:
            after.paste(sp_im, (bx0 - PAD - cx, by0 - PAD - cy), sp_im)
        for j, view in enumerate([before, after]):
            ox = 40 + j * 1040
            draw.text((ox, y_cur + 38), ["BEFORE (RAW)", "AFTER (PROCESSED)"][j], "#A7DAD0", f_sub)
            zoomed = view.resize((cw * 4, ch * 4), Image.Resampling.NEAREST)
            zoomed = zoomed.crop((0, 0, min(980, zoomed.width), min(580, zoomed.height)))
            canvas.paste(zoomed, (ox, y_cur + 68))
            draw.rectangle((ox, y_cur + 68, ox + zoomed.width, y_cur + 68 + zoomed.height), outline="#5A6678", width=2)
        y_cur += 690

    canvas.save(out_path)
    print(f"Zoom QA saved: {out_path.relative_to(REPO)}")


def main() -> None:
    all_records: list[dict] = []

    print("1) Slicing ui_ornaments_v001 (1x4, corner_auto)")
    r1, s1 = slice_1x4(
        "ui_ornaments_v001",
        "ornaments",
        ["hud_mana_socket", "hud_end_turn_seal", "intent_attack", "intent_defend"],
        mode="corner_auto",
    )
    all_records.extend(r1)

    print("2) Slicing ui_card_icons_2x2_v001 (2x2 quadrant grouping, corner_auto)")
    r2, s2 = slice_icons_2x2(
        "ui_card_icons_2x2_v001",
        "card_icons",
        ["icon_sword_strike", "icon_greatsword_heavy", "icon_shield_guard", "icon_flask_heal"],
    )
    all_records.extend(r2)

    print("3) Slicing ui_card_frames_1x4_v001 (1x4, protected isolated sparkle removal)")
    r3, s3 = slice_1x4(
        "ui_card_frames_1x4_v001",
        "card_frames",
        ["frame_attack_blue", "frame_heavy_gold", "frame_guard_bronze", "frame_skill_teal"],
        mode="chroma_star_safe",
    )
    all_records.extend(r3)

    print(f"Watermarks removed (px): ornaments={s1}, icons={s2}, frames={s3}")

    # Copy all 12 processed PNGs into godot/asset-preview/combat_ui/assets/
    GODOT_ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    for rec in all_records:
        src_p = REPO / rec["output_path"]
        shutil.copy2(src_p, GODOT_ASSETS_DIR / src_p.name)

    manifest = dict(
        count=len(all_records),
        watermark_pixels_removed=dict(
            ui_ornaments_v001=s1,
            ui_card_icons_2x2_v001=s2,
            ui_card_frames_1x4_v001=s3,
        ),
        total_residual_magenta_pixels=sum(r["residual_magenta_pixels"] for r in all_records),
        assets=[
            dict(
                id=r["id"],
                source_file=r["source_file"],
                output_path=r["output_path"],
                size=r["size"],
                residual_magenta_pixels=r["residual_magenta_pixels"],
            )
            for r in all_records
        ],
    )
    manifest_path = OUT_DIR / "combat_ui_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Manifest saved: {manifest_path.relative_to(REPO)}")

    build_contact_sheet(all_records, QA_DIR / "combat_ui_contact_sheet_dark.png")
    build_zoom_details(all_records, QA_DIR / "combat_ui_zoom_details.png")

    if manifest["total_residual_magenta_pixels"] > 0:
        raise SystemExit("WARNING: residual magenta detected!")


if __name__ == "__main__":
    main()
