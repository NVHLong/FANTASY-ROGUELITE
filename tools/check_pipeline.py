# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "pillow", "jsonschema"]
# ///
"""Run with python -m uv run tools/check_pipeline.py [metadata.json ...]."""
import json
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

from jsonschema import Draft202012Validator
from PIL import Image

root = Path(__file__).resolve().parents[1]
schema = json.loads((root / "pipeline/manifests/schema.json").read_text())
Draft202012Validator.check_schema(schema)
validator = Draft202012Validator(schema)
if sys.argv[1:]:
    for path in sys.argv[1:]:
        validator.validate(json.loads(Path(path).read_text(encoding="utf-8")))
        print("PASS", path)
    sys.exit(0)

hero = dict(id="hero_001", category="characters", profile="studio_64", view="iso8",
            lighting="top_left", aspect_ratio="9:16", file="hero_001_idle_ne.png",
            frames=8, cell_px=64, direction="NE", fps=8)
mob = dict(hero, id="mob_001", category="monsters", direction="SW", file="mob_001_idle_sw.png")
boss = dict(mob, id="boss_001")
vfx = dict(hero, category="vfx", id="burst", file="burst.png")
for valid in (hero, mob, boss, dict(boss, cell_px=128), vfx, dict(vfx, cell_px=128, wide=True)):
    validator.validate(valid)
for invalid in (dict(hero, cell_px=128), dict(mob, cell_px=128), dict(vfx, cell_px=128),
                dict(hero, direction="SW"), dict(mob, direction="NE"), dict(hero, direction="SE"),
                dict(hero, lighting="right"), dict(hero, frames=0), dict(hero, file="../test.png")):
    assert not validator.is_valid(invalid), invalid
print("PASS metadata schema")

nb = root / ".agents/skills/nb3-pixel-character-craft"
cards = nb / "mannequins/studio_64/iso8/cards"
with TemporaryDirectory() as tmp:
    for direction in ("NE", "SW"):
        source = cards / "ref2_idle_NE_2x4.png"
        if direction == "SW":
            # Upstream supplies east-facing guides only. Mirror each pose in place.
            source = Path(tmp) / "sw.png"
            with Image.open(cards / "ref2_idle_SE_2x4.png") as card:
                w = card.width // 4
                for x in range(0, card.width, w):
                    column = card.crop((x, 0, x + w, card.height))
                    card.paste(column.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (x, 0))
                card.save(source)
        for script, options in [("extract_nb3_strip", ["--archetype", "studio_64", "--layout", "2x4"]),
                                ("stabilize_strip", [])]:
            output = Path(tmp) / f"{direction}_{script}.png"
            subprocess.run([sys.executable, str(nb / "tools" / (script + ".py")),
                            "--input", str(source), "--output", str(output), *options],
                           check=True, stdout=subprocess.DEVNULL)
            with Image.open(output) as strip:
                assert strip.mode == "RGBA" and strip.size == (512, 64)
                for x in range(0, 512, 64):
                    assert strip.crop((x, 0, x + 64, 64)).getbbox()
            print("PASS", direction, script, "8 x 64px")
            source = output

    raw = Path(tmp) / "raw"
    raw.mkdir()
    fixture = Image.new("RGB", (64, 64), "magenta")
    fixture.paste((20, 30, 60), (3, 5, 25, 50))
    fixture.putpixel((3, 6), (170, 20, 190))
    fixture.paste("white", (55, 55, 58, 58))
    source = raw / "fixture.png"
    fixture.save(source)
    original = source.read_bytes()
    subprocess.run([sys.executable, str(root / "pipeline/processing/clean_ref.py"), str(source)],
                   check=True)
    assert source.read_bytes() == original
    processed = Path(tmp) / "processed"
    with Image.open(processed / "fixture_64.png") as cell:
        assert cell.size == (64, 64) and cell.getbbox() == (21, 14, 43, 59)
        assert cell.getpixel((21, 15)) == (28, 20, 48, 255)
        assert set(cell.getchannel("A").tobytes()) == {0, 255}
        with Image.open(processed / "fixture_preview_6x.png") as preview:
            assert preview.size == (384, 384)
            assert preview.tobytes() == cell.resize(preview.size, Image.Resampling.NEAREST).tobytes()
    print("PASS cleanup and 6x preview")
