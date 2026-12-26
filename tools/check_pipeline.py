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

sample = dict(id="test", category="characters", profile="heroic_128", view="iso8",
              lighting="top_left", aspect_ratio="9:16", file="test_idle_se.png",
              frames=4, cell_px=128, direction="SE", fps=8)
validator.validate(sample)
for field, value in dict(cell_px=64, lighting="right", frames=0, file="../test.png").items():
    assert not validator.is_valid({**sample, field: value}), field
print("PASS metadata schema")

nb = root / ".agents/skills/nb3-pixel-character-craft"
with TemporaryDirectory() as tmp:
    for half in ("h0", "h1"):
        source = nb / f"mannequins/heroic_128/iso8/cards/ref2_idle_SE_{half}.png"
        for script, options in [("extract_nb3_strip", ["--archetype", "heroic_128"]),
                                ("stabilize_strip", [])]:
            output = Path(tmp) / f"{script}.png"
            subprocess.run([sys.executable, str(nb / "tools" / (script + ".py")),
                            "--input", str(source), "--output", str(output), *options],
                           check=True, stdout=subprocess.DEVNULL)
            with Image.open(output) as strip:
                assert strip.mode == "RGBA" and strip.size == (512, 128)
                for x in range(0, 512, 128):
                    assert strip.crop((x, 0, x + 128, 128)).getbbox()
            print("PASS", half, script, "4 x 128px")
            source = output
