# Stage 3B village preview

Godot 4.7.2, OpenGL compatibility. Canvas 1080 × 1920, window 540 × 960, 5× units. The hero stands 225 px high in the neutral pose. M switches between the shell and modular village. Z changes the lighting preset. H toggles contact and cast shadows plus rim and ambient color. B returns to the older floor cycle. Press M to restore the village.

## Clearance

The capture script combines all four opaque idle masks, keeps each row's outer bounds, and measures the minimum gap between those rows and HP rectangles. The final column measures the closest distance to a screen edge or dock top at y = 1478. Units are in canvas pixels. Shadows and scenery are excluded from these distances. Foot placement on the painted plaza was reviewed visually. These checks cover resting formations, excluding deliberate attack contact.

| Capture | Bodies | Including HP | Screen or dock |
|---|---:|---:|---:|
| Shell 1v3, both light presets and H states tested | 11 | 11 | 121 |
| Shell 3v3 | 11 | 11 | 169 |
| Shell 3vBoss2 | 7 | 7 | 140 |
| Modular 1v3 | 9 | 7 | 155 |

## Sampling and proportions

[Filter comparison](prop_filter_comparison.png) shows native nearest, linear mipmaps, and Lanczos reduction to a 5 px grid. Linear mipmaps retained the crate seams, barrel bands and small animal silhouettes with fewer broken lines than nearest. The 5 px grid lost facial detail and the flower stems. The 35 Godot copies match the processed PNGs byte for byte. Only environment imports use the new mipmap settings. Units stay nearest.

The shell spans 1024 px (94.8% of the canvas). Source bands of 364, 327 and 170 px render at 393, 353 and 184 px high. Squad mode extends the middle band to 723 px, including the painted side walls. This trades some vertical distortion for space around the 480 px boss. The roofline and bottom tip retain their proportions. The two fence orientations render about 165 and 166 px wide. The cat's breathing tween raises its vertical scale to 0.357× before returning to 0.34×. The sparrow uses the two flight frames during dashes.

| Group | Asset | Native px | Scale |
|---|---|---:|---|
| accent | `column_stump_moss` | 230 × 253 | 0.37× |
| accent | `fence_wood_nw_se` | 308 × 264 | 0.54× |
| accent | `hedge_trimmed_sw_ne` | 346 × 254 | 0.35× |
| accent | `signpost_crossroads` | 187 × 286 | 0.45× |
| arch | `archway_stone_nw_se` | 358 × 449 | 0.55× |
| arch | `bastion_corner_north` | 375 × 504 | 0.56× |
| arch | `cottage_1story_nw_se` | 438 × 444 | 0.68× |
| arch | `house_2story_se` | 462 × 580 | 0.83× |
| arch | `shed_firewood_annex` | 349 × 383 | 0.47× |
| arch | `tree_oak_round` | 396 × 478 | 0.59× |
| base_plinth | `env_base_plinth_cobble_v001` | 789 × 456 | 1.31× horizontal, 1.65× solo or 2.24× squad vertical |
| critter | `cat_sleep_ginger` | 215 × 127 | 0.34× |
| critter | `sparrow_flap_a` | 194 × 195 | 0.19× |
| critter | `sparrow_flap_b` | 221 × 163 | 0.19× |
| critter | `sparrow_perch` | 183 × 153 | 0.19× |
| critter | `squirrel_sit` | 184 × 174 | 0.26× |
| full_shell | `env_001_plinth_v001` | 948 × 861 | 1.08× horizontal, band heights below |
| ground_overlay | `patch_cobble_to_grass_l` | 267 × 170 | 0.73× |
| ground_overlay | `patch_grass_dirt_corner` | 299 × 149 | 0.75× |
| ground_overlay | `path_cobble_ne_sw` | 313 × 172 | 1.05× |
| ground_overlay | `path_dirt_ne_sw` | 314 × 166 | 1.12× |
| ground_overlay | `strip_grass_wildflower_nw_se` | 284 × 151 | 0.76× |
| ground_overlay | `threshold_stone_nw_se` | 303 × 166 | 0.76× |
| landmark | `handcart_wooden_2wheel` | 365 × 305 | 0.36× |
| landmark | `market_stall_nw_se` | 382 × 408 | 0.35× |
| landmark | `well_stone_village` | 319 × 429 | 0.43× |
| prop | `barrel_wooden_bronze` | 282 × 373 | 0.24× |
| prop | `bush_leafy` | 396 × 328 | 0.3× |
| prop | `crate_wooden_iso` | 354 × 379 | 0.21× |
| prop | `fence_wood_ne_sw` | 424 × 402 | 0.39× |
| prop | `flower_pot_terracotta` | 252 × 326 | 0.22× |
| prop | `ivy_vine_drape` | 372 × 400 | 0.2× |
| prop | `lantern_stone_post` | 189 × 407 | 0.4× |
| prop | `rocks_moss_cluster` | 394 × 284 | 0.26× |
| prop | `wildflower_tuft` | 430 × 279 | 0.19× |

Run from the project root with a graphical renderer to refresh the captures and checks.

```powershell
godot --path godot/asset-preview --script res://capture_stage3b.gd
```
