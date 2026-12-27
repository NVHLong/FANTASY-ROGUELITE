# Stage 3B • Uniform island review

Godot 4.7.2 OpenGL compatibility, 1080 × 1920 logical canvas, 540 × 960 desktop. U switches 4× and 5× without changing either island. M swaps layouts, Z changes the light and H changes grounding. All seven requested captures were rendered at full canvas resolution. The comparison pairs use the same open lower layout.

## Clearance in canvas pixels

Rank gap includes HP. The all-unit gap also includes neighbors in the same rank. Values use conservative horizontal spans of all four idle poses with axis-aligned separation. Curb clearance is the estimated minimum from sampled boot spans or the boss oval to a hand-traced interior floor polygon, excluding painted curbs. Distances to screen and cards include bars. The card row begins at y = 1578. The transparent boss sizing guide may pass behind units and buildings. Its solid footprint and HP count for clearance. Shadows and attack motion are excluded.

| View | Rank gap | All-unit gap | Feet to curb | Screen | Cards |
|---|---:|---:|---:|---:|---:|
| Shell 1v3 4×, both H states and sunset | 16 | 9 | 9.3 | 181 | 330 |
| Shell 1v3 5× | 4 | 4 | 7.0 | 163 | 310 |
| Shell 3v3 4× | 9 | 9 | 9.9 | 172 | 300 |
| Shell boss and two escorts 4× | 12 | 9 | 4.0 | 172 | 304 |
| Modular 1v3 4× | 6 | 6 | 23.8 | 189 | 296 |

Use 4× for squads. Extra stress tests kept feet on the floor in all 16 combinations. At 5×, the conservative idle and HP spans overlap in 3v3 and boss formations on both islands. Shell overlap reaches 6 and 22 px respectively. Modular overlap reaches 7 and 21 px. Both 5× solo modes pass on both islands. The shell 1v3 5× comparison uses different foot positions to clear the curb.

## Placement and sampling

The full shell uses 1.08× on both axes (1023.84 × 929.88 px). The modular base uses 1.30× (1025.7 × 592.8 px). All environment pieces use uniform scale. The modular scene uses 12 objects and three seam overlays. The bastion was omitted for roof clearance. The house's painted door is roughly 100 source pixels high. It remains shorter than a 180 px hero at 0.94×. A taller opening would require different artwork or a substantially larger building.

Nearest preserves sharp edges on the terrain, architecture, characters and most accents. At 540 × 960 the barrel hoops and crate slats were less speckled with linear mipmaps. The bird retained more detail with nearest. See [desktop sampling comparison](tiny_filters_nearest_vs_mips.png), with nearest at left and mipmaps on the three smallest sprites at right.

| Modular asset | Bottom center | Uniform factor | Filter |
|---|---:|---:|---|
| `threshold_stone_nw_se` | 225, 1141 | 0.60× | Nearest |
| `patch_grass_dirt_corner` | 170, 1151 | 0.58× | Nearest |
| `strip_grass_wildflower_nw_se` | 853, 1093 | 0.68× | Nearest |
| `house_2story_se` | 496, 1020 | 0.94× | Nearest |
| `cottage_1story_nw_se` | 803, 1091 | 0.80× | Nearest |
| `archway_stone_nw_se` | 221, 1131 | 0.66× | Nearest |
| `tree_oak_round` | 153, 1115 | 0.74× | Nearest |
| `shed_firewood_annex` | 956, 1129 | 0.57× | Nearest |
| `bush_leafy` | 124, 1148 | 0.29× | Nearest |
| `barrel_wooden_bronze` | 889, 1130 | 0.23× | Linear with mipmaps |
| `crate_wooden_iso` | 961, 1152 | 0.23× | Linear with mipmaps |
| `flower_pot_terracotta` | 180, 1157 | 0.28× | Nearest |
| `lantern_stone_post` | 94, 1144 | 0.47× | Nearest |
| `cat_sleep_ginger` | 906, 1162 | 0.30× | Nearest |
| `sparrow_perch` | 795, 785 | 0.21× | Nearest |

The cat breathes uniformly between 0.30× and 0.309×. Both sparrow flight frames use 0.21×. H applies a 54% contact oval, 40% cast with 0.87 skew and 0.38 vertical projection, 44% warm rim and up to 23% ambient shading.
