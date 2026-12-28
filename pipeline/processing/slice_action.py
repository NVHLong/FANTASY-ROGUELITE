# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "opencv-python-headless"]
# ///
"""Slice 1x4 or 2x2 action sheets with global chroma-key, foot_y alignment, and QA review export."""
import argparse
import json
from pathlib import Path
import re

import cv2
import numpy as np
from PIL import Image, ImageDraw

from clean_ref import components, keyed_grid


FOOT_Y = 58
PAD = 3


def proportional_star_mask(rgb: np.ndarray) -> np.ndarray:
    h, w = rgb.shape[:2]
    x0, y0 = int(w * 0.85), int(h * 0.72)
    roi = rgb[y0:, x0:].astype(np.int16)
    r, g, b = roi.transpose(2, 0, 1)
    pale = (np.minimum(r, b) >= 195) & (np.abs(r - b) <= 48) & (g >= 45) & (np.minimum(r, b) - g >= 35)
    dark = np.maximum.reduce([r, g, b]) < 85
    dil_dark = cv2.dilate(dark.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    pale &= ~dil_dark
    _, lab, stats, _ = cv2.connectedComponentsWithStats(pale.astype(np.uint8), connectivity=8)
    mask = np.zeros((h, w), dtype=bool)
    max_area = int(w * h * 0.012)
    for i in range(1, len(stats)):
        area = int(stats[i, cv2.CC_STAT_AREA])
        if 25 <= area <= max_area:
            comp = lab == i
            if not (cv2.dilate(comp.astype(np.uint8), np.ones((3, 3), np.uint8)) & dark).any():
                mask[y0:, x0:] |= comp
    return mask


def global_chroma_key(rgba: np.ndarray) -> np.ndarray:
    """Global #FF00FF chroma-key across entire image + gentle purple edge despill."""
    out = rgba.copy()
    star = proportional_star_mask(out[:, :, :3])
    r, g, b, a = out.astype(np.int16).transpose(2, 0, 1)
    low = np.minimum(r, b)
    excess = low - g
    key = (low > 116) & (excess > 60) & (np.abs(r - b) < 88) & (g < 154)
    keep = (a >= 128) & ~(key | star)

    # Gentle edge despill only on pixels adjacent to keyed matte
    fringe = keep & (excess > 14) & (np.abs(r - b) < 88)
    adj = cv2.dilate(key.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    edge = fringe & adj
    for _ in range(3):
        edge |= fringe & (cv2.dilate(edge.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0)
    lift = np.minimum(excess[edge] // 2, 44)
    restored = g[edge] + lift
    out[:, :, 0][edge] = np.clip(restored + np.clip(r[edge] - b[edge], 0, 44) // 2, 0, 255)
    out[:, :, 1][edge] = np.clip(restored, 0, 255)
    out[:, :, 2][edge] = np.clip(restored - np.clip(r[edge] - b[edge], 0, 44) // 2, 0, 255)
    out[~keep] = 0
    return out


def residual_magenta_count(rgba: np.ndarray) -> tuple[int, float]:
    r, g, b, a = rgba.astype(np.int16).transpose(2, 0, 1)
    opaque = int((a > 0).sum())
    if opaque == 0:
        return 0, 0.0
    hue = cv2.cvtColor(rgba[:, :, :3].copy(), cv2.COLOR_RGB2HSV)[:, :, 0]
    cnt = int(((a > 0) & (hue >= 135) & (hue <= 165) & (np.minimum(r, b) > 120) & (np.minimum(r, b) - g > 48)).sum())
    return cnt, round(cnt / float(opaque), 6)


def quantize_frames_shared(crops: list[np.ndarray], colors: int) -> list[np.ndarray]:
    """Quantize a list of RGBA crops with a single shared palette (preserving crisp cyan/amber accents)."""
    if colors <= 0:
        return crops
    # Collect all opaque pixels across the 4 frames to build one shared palette
    opaque_pixels = np.concatenate([c[c[:, :, 3] >= 128, :3] for c in crops if (c[:, :, 3] >= 128).any()], axis=0)
    if len(opaque_pixels) == 0:
        return crops
    # Subsample if huge, and upweight saturated cyan/amber accent pixels so runes & core stay razor-sharp
    rgb_f = opaque_pixels.astype(np.int16)
    sat = rgb_f.max(axis=1) - rgb_f.min(axis=1)
    accents = opaque_pixels[sat >= 75]
    if len(accents) > 0:
        boost = np.repeat(accents, 4, axis=0)
        sample = np.concatenate([opaque_pixels, boost], axis=0)
    else:
        sample = opaque_pixels
    # Build a 1D strip image to fit a shared MEDIANCUT palette
    side = int(np.ceil(np.sqrt(len(sample))))
    buf = np.zeros((side * side, 3), dtype=np.uint8)
    buf[:len(sample)] = sample
    pal_img = Image.fromarray(buf.reshape(side, side, 3), "RGB").quantize(
        colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    )
    out = []
    for c in crops:
        alpha = c[:, :, 3] >= 128
        q = Image.fromarray(c[:, :, :3], "RGB").quantize(palette=pal_img, dither=Image.Dither.NONE).convert("RGB")
        arr = np.zeros_like(c)
        arr[alpha, :3] = np.array(q)[alpha]
        arr[alpha, 3] = 255
        out.append(arr)
    return out


def slice_2x2_review(
    image: Image.Image,
    out_dir: Path,
    name: str,
    fps: int = 8,
    target_h: int = 0,
    colors: int = 0,
    scale_ref_frame: int = 3,
) -> dict:
    """Slice a 2x2 action sheet via hard quadrant split -> global chroma-key -> body-sole foot_y alignment -> shared scale."""
    full_rgba = np.array(image.convert("RGBA"))
    H, W = full_rgba.shape[:2]
    mid_y, mid_x = H // 2, W // 2
    quads = [
        full_rgba[0:mid_y, 0:mid_x],      # F1: top-left
        full_rgba[0:mid_y, mid_x:W],      # F2: top-right
        full_rgba[mid_y:H, 0:mid_x],      # F3: bottom-left
        full_rgba[mid_y:H, mid_x:W],      # F4: bottom-right (standing recovery ref)
    ]

    # (a) Hard quadrant split FIRST, then global #FF00FF chroma-key + despill per quadrant
    keyed_quads = []
    body_stats = []  # (full_bbox, body_bottom_y, body_cx, body_h)
    for qi, q in enumerate(quads):
        kq = global_chroma_key(q)
        keep = kq[:, :, 3] >= 128
        # Strip tiny cross-quadrant seam specks touching the hard quadrant split border
        _, blab, bstats, _ = cv2.connectedComponentsWithStats(keep.astype(np.uint8), connectivity=8)
        qh, qw = keep.shape
        for bi in range(1, len(bstats)):
            bx0, by0, bw, bh, barea = bstats[bi]
            if barea < 120 and (by0 == 0 or by0 + bh >= qh or bx0 == 0 or bx0 + bw >= qw):
                keep[blab == bi] = False
                kq[blab == bi] = 0
        ys, xs = np.where(keep)
        if len(xs) == 0:
            raise ValueError(f"{name}: quadrant {qi} is empty after chroma-key")
        fx0, fx1 = int(xs.min()), int(xs.max()) + 1
        fy0, fy1 = int(ys.min()), int(ys.max()) + 1

        # (b) Find main body component (largest connected component) for true boot sole foot_y
        _, lab, stats, _ = cv2.connectedComponentsWithStats(keep.astype(np.uint8), connectivity=8)
        areas = stats[1:, cv2.CC_STAT_AREA]
        main_id = int(np.argmax(areas)) + 1
        by, bx = np.where(lab == main_id)
        body_y0, body_y1 = int(by.min()), int(by.max()) + 1
        body_h = body_y1 - body_y0
        # Horizontal anchor from lower 25% of main body (legs/boots) for rock-steady stance
        leg_rows = by >= (body_y1 - max(4, int(body_h * 0.25)))
        body_cx = int(round((int(bx[leg_rows].min()) + int(bx[leg_rows].max())) * 0.5))

        keyed_quads.append(kq)
        body_stats.append(((fx0, fy0, fx1, fy1), body_y1 - 1, body_cx, body_h))

    # (c) ONE shared scale across all 4 frames anchored to scale_ref_frame (F4 standing for attacks, F1 for KO)
    ref_idx = max(0, min(3, scale_ref_frame))
    ref_body_h = body_stats[ref_idx][3]
    scale = (float(target_h) / float(ref_body_h)) if target_h > 0 else 1.0

    scaled_frames = []
    scaled_meta = []  # (body_bottom_y, body_cx, body_h) in scaled crop coords
    for kq, ((fx0, fy0, fx1, fy1), body_bot, body_cx, body_h) in zip(keyed_quads, body_stats):
        crop = kq[fy0:fy1, fx0:fx1].copy()
        rel_bot = body_bot - fy0
        rel_cx = body_cx - fx0
        if abs(scale - 1.0) > 1e-4:
            nw = max(1, round(crop.shape[1] * scale))
            nh = max(1, round(crop.shape[0] * scale))
            crop = np.array(Image.fromarray(crop, "RGBA").resize((nw, nh), Image.Resampling.NEAREST))
            rel_bot = min(nh - 1, round(rel_bot * scale))
            rel_cx = min(nw - 1, round(rel_cx * scale))
            s_body_h = max(1, round(body_h * scale))
        else:
            s_body_h = body_h
        scaled_frames.append(crop)
        scaled_meta.append((rel_bot, rel_cx, s_body_h))

    # (d) Optional shared palette quantization (e.g. boss_001 24-32 colors keeping cyan runes & amber core crisp)
    if colors > 0:
        scaled_frames = quantize_frames_shared(scaled_frames, colors)

    # Compute unified canvas so every frame's main-body boot sole aligns on foot_y
    max_above = max(rel_bot for rel_bot, _, _ in scaled_meta)
    max_below = max(max(0, c.shape[0] - 1 - rel_bot) for c, (rel_bot, _, _) in zip(scaled_frames, scaled_meta))
    max_left = max(rel_cx for _, rel_cx, _ in scaled_meta)
    max_right = max(c.shape[1] - rel_cx for c, (_, rel_cx, _) in zip(scaled_frames, scaled_meta))

    cell_w = PAD + max_left + max_right + PAD
    cell_h = PAD + max_above + 1 + max_below + PAD
    foot_y = PAD + max_above
    anchor_x = PAD + max_left

    cells = []
    total_res = 0
    total_opaque = 0
    body_heights = []
    for c, (rel_bot, rel_cx, s_body_h) in zip(scaled_frames, scaled_meta):
        cell = np.zeros((cell_h, cell_w, 4), dtype=np.uint8)
        ch, cw = c.shape[:2]
        ox = anchor_x - rel_cx
        oy = foot_y - rel_bot
        cell[oy:oy + ch, ox:ox + cw] = c
        res_cnt, _ = residual_magenta_count(cell)
        total_res += res_cnt
        total_opaque += int((cell[:, :, 3] > 0).sum())
        body_heights.append(int(s_body_h))
        cells.append(Image.fromarray(cell, "RGBA"))

    out_dir.mkdir(parents=True, exist_ok=True)
    strip = Image.new("RGBA", (cell_w * 4, cell_h))
    for i, cell in enumerate(cells):
        strip.paste(cell, (i * cell_w, 0))
    strip.save(out_dir / f"{name}_strip.png")

    # Contact sheet with green foot_y baseline across all 4 frames (upscaled cleanly if tiny)
    cs_scale = 3 if cell_h < 120 else 1
    cs_w, cs_h = cell_w * 4 * cs_scale, cell_h * cs_scale
    cs = Image.new("RGB", (cs_w, cs_h), "#2E3540")
    strip_up = strip.resize((cs_w, cs_h), Image.Resampling.NEAREST) if cs_scale > 1 else strip
    cs.paste(strip_up, (0, 0), strip_up)
    draw = ImageDraw.Draw(cs)
    gy = foot_y * cs_scale + (cs_scale // 2)
    draw.line([(0, gy), (cs_w - 1, gy)], fill="#39E86B", width=max(1, cs_scale // 2))
    for i in range(1, 4):
        draw.line([(i * cell_w * cs_scale, 0), (i * cell_w * cs_scale, cs_h - 1)], fill="#4A5568", width=1)
    cs.save(out_dir / "contact_sheet.png")

    # Animated preview.gif (upscaled to crisp 3x if pixel-grid size)
    gif_frames = []
    gw, gh = cell_w * cs_scale, cell_h * cs_scale
    for cell in cells:
        up = cell.resize((gw, gh), Image.Resampling.NEAREST) if cs_scale > 1 else cell
        bg = Image.new("RGB", (gw, gh), "#2E3540")
        bg.paste(up, (0, 0), up)
        gif_frames.append(bg.convert("P", palette=Image.Palette.ADAPTIVE))
    gif_frames[0].save(
        out_dir / "preview.gif",
        save_all=True,
        append_images=gif_frames[1:],
        duration=round(1000 / max(1, fps)),
        loop=0,
        disposal=2,
    )

    report = dict(
        id=name,
        layout="2x2_quadrant",
        frames=len(cells),
        shared_scale=round(scale, 5),
        cell_size=[cell_w, cell_h],
        foot_y=foot_y,
        below_foot_px=int(max_below),
        f4_standing_body_h_px=int(body_heights[3]),
        body_heights_px=body_heights,
        height_diff_px=int(max(body_heights) - min(body_heights)),
        palette_colors=colors if colors > 0 else "native",
        residual_magenta_pixels=total_res,
        residual_magenta_ratio=round(total_res / float(max(1, total_opaque)), 6),
    )
    (out_dir / "qa_report.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"2x2 review -> {out_dir} | cell={cell_w}x{cell_h} | foot_y={foot_y} (below={max_below}) | f4_h={body_heights[3]}px | res={total_res}")
    return report


def segment(pixels):
    cleaned = global_chroma_key(pixels)
    mask = cleaned[:, :, 3] >= 128
    islands = sorted(components(mask), key=len, reverse=True)
    if len(islands) < 4 or len(islands[3]) < len(islands[0]) * .2:
        raise ValueError("Expected four distinct connected action poses")
    poses = []
    for island in islands[:4]:
        y, x = np.asarray(island).T
        left, right = int(x.min()), int(x.max()) + 1
        body = np.zeros((len(mask), right - left), dtype=bool)
        body[y, x - left] = True
        pose = cleaned[:, left:right].copy()
        pose[~body] = 0
        poses.append((left, body, pose))
    return sorted(poses, key=lambda item: item[0])


def front_boot(body, bottom, pitch, east):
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
    def excess(rgb):
        return np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]

    ref = np.array(reference.convert("RGBA"), dtype=np.int16)
    limit = max(8, int(excess(ref)[ref[..., 3] > 0].max()))
    rgba = np.array(frame, dtype=np.int16)
    mask = rgba[..., 3] > 0
    inside = np.lib.stride_tricks.sliding_window_view(np.pad(mask, 1), (3, 3)).all((2, 3))
    spill = excess(rgba)
    edge = mask & ~inside & (spill > limit)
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
                patch = pixels[y.clip(0, len(body) - 1)[:, None], x.clip(start, end - 1)]
                patch[:, (x < start) | (x >= end)] = 0
                patch[(y < top) | (y >= bottom)] = 0
                samples.append(patch)
        frame = keyed_grid(Image.fromarray(np.median(samples, axis=0).astype(np.uint8)), 3)
        if frame.getbbox()[3] != FOOT_Y + 1:
            raise ValueError("Missing ground contact")
        frames.append(despill_edges(frame, reference))
    extent = max(max(pad - f.getbbox()[0], f.getbbox()[2] - pad) for f in frames)
    width = max(64, 16 * ((extent + 8) // 8))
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
    preview = [palette.crop((x, 0, x + width, 64)).resize((width * 5, 320), Image.Resampling.NEAREST)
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
    parser.add_argument("--layout", choices=["1x4", "2x2"], default="1x4")
    parser.add_argument("--review-dir", type=Path, help="Output dir for 2x2 review (default: art/review/<stem>)")
    parser.add_argument("--fps", type=int, default=8)
    parser.add_argument("--target-h", type=int, default=0, help="Uniform nearest-neighbor target standing body height for 2x2")
    parser.add_argument("--scale-ref-frame", type=int, default=3, help="0-indexed frame used as standing height ref (3=F4 default, 0=F1 for KO)")
    parser.add_argument("--colors", type=int, default=0, help="Optional shared palette color count (e.g. 28 for boss_001)")
    parser.add_argument("--pitch", type=float, help="Override shared pitch in source pixels")
    parser.add_argument("--stage", action="store_true", help="Copy the PNG into the Godot preview project")
    parser.add_argument("--front-x", nargs=4, type=float, help="Source front boot x per pose, -1 for automatic")
    args = parser.parse_args()
    src = args.sheet.resolve(strict=True)

    if args.layout == "2x2":
        repo = Path(__file__).resolve().parents[2]
        out_dir = args.review_dir or (repo / "art/review" / src.stem)
        with Image.open(src) as sheet:
            slice_2x2_review(sheet, out_dir, src.stem, fps=args.fps, target_h=args.target_h, colors=args.colors, scale_ref_frame=args.scale_ref_frame)
        raise SystemExit(0)

    match = re.fullmatch(r"([a-z0-9_]+)_([a-z0-9]+)_(NE|SW)(?:_1x4)?(?:_v[0-9]+)?[.](?:png|jpg|jpeg)", src.name)
    if not match or src.parent.name != "raw" or match[2] == "idle":
        parser.error("Expected raw/<id>_<action>_<NE|SW>_1x4[_vNNN].png or .jpg")
    dest = src.parent.parent / "processed"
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
