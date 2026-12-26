# Asset naming

Use `art/<category>/<id>/`. Choose a category from references, characters, monsters, vfx, environments, props, cards or ui. Use lowercase ASCII snake_case for IDs and filenames. Start IDs with a letter. Keep IDs stable across revisions.

- Preserve source files under `raw/`. Git LFS tracks lowercase PNG, GIF, VOX and GLB extensions anywhere below this directory.
- Name character and monster strips `<id>_<action>_<direction>.png`. Use lowercase compass directions in filenames and uppercase in metadata. Use NE for heroes and SW for monsters.
- Use `<id>_slices.png` for ply2d strips. Keep the converter's `.stack.json` separate from project metadata.
- Put each exported strip or static file in its own subdirectory with a sibling `metadata.json`. The file field is a basename. Use Git for revisions.

Example path: `art/characters/test/idle/ne/metadata.json`

```json
{
  "id": "test",
  "category": "characters",
  "file": "test_idle_ne.png",
  "profile": "studio_64",
  "view": "iso8",
  "lighting": "top_left",
  "aspect_ratio": "9:16",
  "cell_px": 64,
  "frames": 8,
  "direction": "NE",
  "fps": 8
}
```

Run `python -m uv run tools/check_pipeline.py path/to/metadata.json` from the repository root. The [schema](../pipeline/manifests/schema.json) checks metadata fields. Check actual file dimensions, location and naming separately. Profile, view, lighting and aspect ratio identify the target project for every category. Character and monster strips require animation fields. Approved concept references use `asset_role: concept_ref1` and a relative `raw_path` instead.
