"""Synthetic geometry only. Run with python pipeline/processing/test_slice_action.py."""
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image
import numpy as np

from slice_action import export, slice_action


def test_action():
    ref = Image.open(Path(__file__).resolve().parents[2] /
                     "art/characters/hero_001/processed/hero_001_ref1_v001_64.png")
    # Four connected masks with asymmetric margins and a 72-pixel extension.
    sheet = Image.new("RGB", (309, 80), "magenta")
    for index, front in enumerate([43, 125, 207, 268]):
        sheet.paste("navy", (front-15, 15, front+1, 50))
        sheet.paste("navy", (front-3, 50, front+3, 60))
        sheet.paste("navy", (front-17, 49, front-11, 55 if index == 1 else 59))
        if index == 2:
            sheet.paste('navy', (front, 30, front+12, 34))
        if index == 1:
            sheet.paste("navy", (front-36, 30, front+36, 34))
    sheet.paste("white", (299, 70, 304, 75))
    sheet = sheet.resize((309*6, 80*6), Image.Resampling.NEAREST)
    frames = slice_action(sheet, ref)
    assert all(f.width == frames[0].width and f.height == 64 for f in frames)
    assert frames[0].width >= 80
    for index, f in enumerate(frames):
        a = np.array(f)[:, :, 3]
        front = f.width // 2 + 7
        assert np.where(a[58])[0].tolist() == list(range(front-3, front+3))
        assert np.where(a[:, front-13])[0][-1] == (53 if index == 1 else 57)
        assert f.getbbox()[1] == 14 and f.getbbox()[3] == 59
    box = frames[1].getbbox()
    assert box[2] - box[0] == 72
    with TemporaryDirectory() as tmp:
        folder = Path(tmp).resolve()
        export(frames, folder, "test")
        for suffix, times in [("", [140, 80, 120, 100]), ("_10fps", [100]*4)]:
            with Image.open(folder / f"test_preview_5x{suffix}.gif") as gif:
                assert gif.n_frames == 4 and gif.info["loop"] == 0
                for i in range(4):
                    gif.seek(i)
                    assert gif.info["duration"] == times[i]


if __name__ == "__main__":
    test_action()
    print("PASS uniform action sizing, lifted heel, alignment and GIFs")
