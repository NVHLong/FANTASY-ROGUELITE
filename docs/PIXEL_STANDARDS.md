# Pixel standards

## Locked presentation

Use a 1080 × 1920 portrait canvas (9:16), isometric three-quarter view (`iso8`) and a screen-space top-left key light. Keep highlights on upper-left planes and cast shadows toward the lower right. Correct lighting and handedness after any horizontal flip.

## Character and monster strips

Use `heroic_128` exclusively. Each frame occupies a transparent 128 × 128 RGBA cell. Aim for an 85–91 px standing figure with a consistent ground contact at (64, 110). Keep room for equipment and motion. Check all eight compass directions for foot sliding, clipped edges and inconsistent silhouettes.

The upstream pose guides use 16:9 source cards with four poses in a row. Extract h0 then h1 using `--archetype heroic_128`. Each half is 512 × 128. Join in time order for an eight-frame 1024 × 128 strip. Stabilize without head locking or forced symmetric bob. Inspect at native size and integer zoom for jitter, matte residue and stray pixels.

## Preview

Use lossless textures, nearest filtering, no mipmaps and whole-pixel translations. Godot uses canvas_items with integer stretch and preserved aspect ratio. Use a 1080 × 1920 or larger display area for a full native preview. The stage centers its sprite slots. Account for the foot anchor when aligning a strip with the floor.

For SpriteStack2D, use equal-width horizontal slices with the ground first. Assign the sheet and exact slice count. Verify the projected shadow and stack alignment at the intended scale.
