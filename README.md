# FANTASY-ROGUELITE · Stage 1

See [naming and metadata](docs/ASSET_NAMING.md) and [pixel standards](docs/PIXEL_STANDARDS.md). Open `godot/asset-preview/project.godot` in Godot 4.3+ and run the main scene. The slots start empty and the four buttons have no actions.

## Local checks in PowerShell

Run from the Git root. Adjust the Godot executable path on another machine.

```powershell
python -m uv run tools/check_pipeline.py
tools/node_modules/.bin/ply2d.cmd --help
$godot = 'D:\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path godot/asset-preview --import
& $godot --path godot/asset-preview --resolution 1080x1920 --script res://smoke.gd
```

The pipeline check validates the schema and uses temporary files for NE and mirrored SW studio_64 idle cards and reference cleanup. The graphical test samples one hero, one to three mobs and two levels of an eight-slice stack at both unit zoom levels in memory. Look for PASS messages.

## Restore dependencies on a fresh checkout

Use Python 3.10+, Node 20+, Git, Git LFS and PowerShell 7.4+ (binary archive pipe). The project includes the sprite-stacking skill and Godot adapter from danielwh2/ply2d revision d375859b6950fd9b33c91dbf69a991bbf1e4a784. The CLI is pinned locally in tools. The two upstream checkouts and expanded NB3 skill are ignored.

```powershell
git lfs install --local
python -m pip install --user uv
npm.cmd ci --prefix tools --ignore-scripts
git clone https://github.com/danielwh2/ply2d.git tools/ply2d
git -C tools/ply2d checkout --detach d375859b6950fd9b33c91dbf69a991bbf1e4a784
git clone https://github.com/cayden970207/nb3-pixel-character-craft.git tools/nb3-pixel-character-craft
git -C tools/nb3-pixel-character-craft checkout --detach 519beae0b306bdc26e19b371b8ad16fd8456d641
New-Item -ItemType Directory .agents/skills/nb3-pixel-character-craft
git -C tools/nb3-pixel-character-craft archive HEAD | tar -xf - -C .agents/skills/nb3-pixel-character-craft
```
