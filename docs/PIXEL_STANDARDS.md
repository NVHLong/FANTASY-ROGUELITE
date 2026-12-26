# Pixel standards

## Locked presentation

Use a 1080 × 1920 portrait canvas (9:16), isometric three-quarter view (`iso8`) and `top_left` screen-space lighting. Heroes face NE from the lower left. Mobs and bosses face SW from the upper right. Draw shadows down and right. Check lighting and handedness after any mirror operation.

## Studio cells

Use `studio_64` throughout. The standard cell is 64 × 64 RGBA. Keep the approved hero around 40–46 logical pixels tall, centered horizontally with the last occupied foot row at y = 58 (zero-based). The stage uses (32, 58) as the anchor. Keep five transparent rows below the feet in a standing pose.

Only monster `boss_001` and VFX marked `"wide": true` may use a 128 × 128 cell. Keep the same logical pixel size, shading and outline thickness. The larger canvas gives twice the reach in each dimension. A 128 px cell at 5× spans 640 screen pixels. Check large effects and bosses separately from the standard formation.

## Reference cleanup

From the Git root run

```powershell
python -m uv run pipeline/processing/clean_ref.py art/characters/hero_001/raw/hero_001_ref1_v001.png
```

Use a square, grid-aligned single-pose PNG. The cleaner samples cell centers with nearest-neighbor, keys the magenta matte and suppresses edge spill. It keeps the largest eight-connected island and other islands of at least 16 logical pixels. Use `--min-area` to preserve smaller intentional details. The lowest retained pixel sets `--foot-y` (default 58). Inspect floating gear and shadows before using this rule on other poses.

The sibling `processed/` directory receives `*_64.png` and `*_preview_6x.png` (384 × 384). Repeating the command refreshes these derivatives. A raw concept manifest uses `asset_role` equal to `concept_ref1` and includes `raw_path`. Frame count and playback speed apply to animation strips.

## Strips and preview

Extract a 2 × 4 guide with `--archetype studio_64 --layout 2x4` for eight frames in a 512 × 64 strip. Stabilize without head locking or forced symmetric bob. Check foot planting and silhouette height against the approved reference. The smoke test mirrors SE guide poses for SW because upstream has no SW card.

Keep textures lossless with nearest filtering, no mipmaps and integer translations. Godot uses canvas_items, integer stretch and preserved aspect ratio. The preview stage uses 5× for units and VFX. Anchors in screen pixels are Hero (270, 1290), Mob (810, 770), Mob2 (390, 530) and Mob3 (690, 1190).

| Zoom | Full cell | Side clearance | 1v1 horizontal gap | 1v3 closest gap |
| --- | --- | --- | --- | --- |
| 5× | 320 px | 110 px | 220 px | 100 px |
| 6× | 384 px | 78 px | 156 px | 36 px |

The closest gap measures separation along the axis with more clearance for each pair of full cells. Both layouts clear the card row. Use 5× for group previews and 6× for detail checks.

For SpriteStack2D use equal-width horizontal slices with the ground first. Assign the sheet and exact slice count. Verify stack alignment and shadow direction.
