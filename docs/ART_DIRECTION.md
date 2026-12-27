# FANTASY-ROGUELITE — Visual Direction Lock (`ART_DIRECTION.md`)

**Status:** Stage 2 LOCKED — Cutaway Isometric 2:1 Diorama + Daylight Sky + Navy-Brass UI (Approved Combat Mockup `2e00c7ec.png` · `studio_64` `5×` · `NE ↔ SW`)  
**Technical Baseline:** [PIXEL_STANDARDS.md](PIXEL_STANDARDS.md) · [ASSET_NAMING.md](ASSET_NAMING.md) · [schema.json](../pipeline/manifests/schema.json)  
**Target Style:** Chunky Warm-Fantasy Tactical Pixel RPG (`studio_64` · `iso8` · `9:16` Portrait · `1080×1920` / Logical `216×384`)

---

## 1. Visual Pillar & Style Identity

FANTASY-ROGUELITE pairs **compact, chunky Sword-of-Convallaria-inspired tactical RPG silhouettes** with a **muted warm-fantasy daylight palette** and crisp portrait combat readability.

- **Approved Visual Anchor:** `art/characters/hero_001/raw/hero_001_ref1_v001.png` (Aurelia, Sunblade Knight — facing `NE`, cleaned to `43×45` logical px inside `64×64` via `pipeline/processing/clean_ref.py`, `foot_y = 58`).
- **Standard Unit Target (`studio_64` Chunky Pixel Craft):**
  - **Cell & Proportions:** `64×64` RGBA cell (`foot_y = 58`), **`~40–48` logical px tall** (`~2.2–2.6` heads, compact chunky chibi proportions; `hero_001` verified at `43×45 px`).
  - **Outlines:** Thick, continuous, closed **`1px` dark espresso-black outer outline (`#261B1A`)** around the outer silhouette and major weapon/shield contours.
  - **Shading Discipline:** **Max 3 flat shades per material** (lit / mid / shadow) — crisp, readable color clusters, zero sub-pixel gradients, zero anti-aliasing, zero painterly blur, zero mixels.
  - **Palette Mood:** **Muted warm-fantasy** — earthy honey-ochre, weathered slate-teal, antique brass-gold, warm leather brown, and cool ice-steel accents (never oversaturated neon).
- **Boss & Wide VFX Canvas Option:**
  - `boss_001` and wide combat VFX use a **`128×128` canvas at the exact same `5×` display scale (`640×640` screen px)** and identical logical pixel density as `studio_64` units — never shrink pixel size to fake HD detail.
- **Texel Density & Stage Scale (`5×` Default Integer Scale):**
  - Standard Units (`studio_64`, `64×64`): rendered at **`5×` integer scale** (`320×320` screen px on `1080×1920`, `foot_y = 58`), leaving **`100 px` 1v3 formation gaps** cleanly across the portrait battle arena.
  - Boss / Wide VFX (`128×128`): rendered at **`5×` integer scale** (`640×640` screen px).
  - Environments (`env_001`, `env_002`): **Primary choice (SoC HD-2D look):** higher-detail sunlit atmospheric pixel backdrop (`360×640` @ `3×` nearest-neighbor → `1080×1920`) for lush architectural depth behind chunky actors; **Strict 1:1 texel alternative:** `216×384` @ `5×` nearest-neighbor → `1080×1920`.
  - Rigid Props (`ply2d`): `32–44` slices rendered at **`4×` integer scale** (`ShowcaseStage.tscn` Prop slot `(760, 1220)`).
- **True Isometric Battle Facing Pairing (LOCKED):**
  - **Heroes (`hero_001`..`003`):** **`NE`** (3/4 rear-right combat stance, lower-left battle position `(300, 1060)`).
  - **Monsters / Boss (`mob_001`..`003`, `boss_001`):** **`SW`** (3/4 front-left combat stance, upper-right battle position `(780, 660)`, native `top_left` lighting).
  - Record this `NE ↔ SW` pairing explicitly in each asset's `metadata.json`.

---

## 2. Master Muted Warm-Fantasy Color Palette

> **Chroma-Key Rule:** Pure magenta (`#FF00FF`) is reserved exclusively for NB3 generation matte backgrounds. Never use pure magenta or hot-pink glows inside characters, monsters, props, or VFX.

### 2.1 Hero Palette (Anchored to Approved `hero_001_ref1_v001.png`)

| Role | Name | Lit / Mid / Shadow (Max 3 Shades) | Usage |
|---|---|---|---|
| Cloak / Cloth | Weathered Slate-Teal | `#6D939B` / `#4E727C` / `#344E59` | Aurelia's cape, heroic cloth layers |
| Brass / Gold | Antique Sun-Brass | `#E5C470` / `#B88F48` / `#7A592D` | Pauldrons, shield rim, sword crossguard |
| Hair / Warm Tan | Honey Ochre | `#D9B37C` / `#A87F51` / `#704E32` | Aurelia's hair, warm leather trim |
| Steel / Blade | Pale Ice-Steel | `#E3F5FA` / `#9CB4C2` / `#5B6E7D` | Broadsword blade, greaves, armor rivets |
| Leather / Boots | Warm Chestnut | `#8C5F3C` / `#66422A` / `#452B1D` | Gauntlets, boots, belts |
| Accent | Muted Crimson | `#C94F54` / `#99353B` / `#632229` | Cloak clasps, tassels, gems (`hero_001_skin_01` / emblems) |
| Skin | Warm Peach | `#F0C6A8` / `#D19B7B` / `#9E6D55` | Cheek/profile glimpse & front card portraits |
| Outer Outline | Dark Espresso-Black | `#261B1A` | Thick closed 1px outer silhouette & weapon outline |

### 2.2 Enemy Palette (Earthy Moss, Fungal Violet, Rusted Iron)

| Role | Name | Lit / Mid / Shadow (Max 3 Shades) | Usage |
|---|---|---|---|
| Goblin Skin | Moss Olive | `#84A656` / `#5A7A3A` / `#374D24` | `mob_001` goblin skin, corrupted vines |
| Fungal / Arcane | Muted Plum-Violet | `#8F68AD` / `#624380` / `#3D2754` | `mob_002` mushroom caps, tattered enemy cloth |
| Arcane Glow | Biolume Cyan | `#9CF5EA` / `#45C7BE` / `#267A7D` | Spore spots, soul-flames (chroma-safe) |
| Bone / Stone | Weathered Sandstone | `#D6CEBC` / `#A39B8B` / `#69645E` | `mob_003` bone plates, `boss_001` golem stone |
| Rust / Iron | Rusted Ochre | `#BA6743` / `#8A452B` / `#54291B` | Goblin cleavers, notched spears, iron bands |
| Boss Core Accent | Molten Amber | `#FFE082` / `#E88B2E` / `#994318` | `boss_001` rune core & telegraph glow |
| Outer Outline | Dark Espresso-Black | `#261B1A` | Thick closed 1px outer outline (shared unit cohesion) |

### 2.3 Environment Palette (Quiet Sunlit Daylight)

| Role | Name | Hex | Usage |
|---|---|---|---|
| Arena Stone Lit | Sunlit Limestone | `#C2BCAA` | Isometric floor tiles (upper-left lit) |
| Arena Stone Mid | Weathered Flagstone | `#969487` | Standard floor midtone |
| Arena Stone Shadow | Cool Moss-Slate | `#5B6161` | Tile cracks, cast architecture shadows |
| Foliage Highlight | Warm Meadow Moss | `#8FB55B` | Sun-struck moss, ivy tips |
| Foliage Mid | Sanctuary Fern | `#547D47` | Midground shrubs, vines |
| Foliage Deep | Canopy Pine | `#2C4738` | Deep framing foliage, bottom HUD vignette |
| Sky / Mist | Daylight Cerulean | `#8BC4E6` | Upper sky gradient & distant air |
| Sunlight Shaft | Warm Sunbeam | `#F7E3AA` | Diagonal top-left light rays (`15–25%` alpha) |
| Spire Marble | Alabaster Mist | `#D8E0E8` | `env_002` sunlit terrace tiles |
| Spire Crystal | Glacier Teal | `#4FA8B5` | `env_002` obelisks & arcane pillars |

### 2.4 VFX Palette (High-Luminance, Chroma-Safe, Max 3–4 Flat Bands)

| Element | Core (Peak) | Mid Glow | Edge / Trail | Dark Ink |
|---|---|---|---|---|
| Physical / Steel Slash | `#FFFFFF` | `#DDF2FA` | `#7A9EB8` | `#261B1A` |
| Radiant / Holy | `#FFF9D6` | `#F2C249` | `#CC7429` | `#4A2516` |
| Arcane / Frost | `#E6FFFF` | `#59D6E6` | `#3B79B8` | `#1E2E4A` |
| Ember / Fire | `#FFF0B3` | `#E88735` | `#B83B2E` | `#3D1A1A` |
| Poison / Spore | `#E4F7A1` | `#74B844` | `#3E753B` | `#213621` |
| Hit-Flash / Impact | `#FFFFFF` | `#FFE07D` | `#E37836` | `#261B1A` |

### 2.5 Card Rarity Frames

| Rarity | Outer Border | Frame Main | Inner Bevel Highlight | Title Plate | Gem / Accent |
|---|---|---|---|---|---|
| **Common** | `#261B1A` | `#7F8794` | `#BDC4CF` | `#383D47` | `#D8DFE8` |
| **Uncommon** | `#1F3328` | `#468C63` | `#86CC9E` | `#274534` | `#6CE09C` |
| **Rare** | `#1E2C47` | `#3D73BA` | `#8BBCEB` | `#243C63` | `#61C8F2` |
| **Epic** | `#301F42` | `#7F4EB3` | `#BF96E6` | `#42295E` | `#D4A6FF` |
| **Legendary** | `#452614` | `#D99B34` | `#F7E394` | `#593518` | `#E86438` |

---

## 3. Lighting & Outline Rules

### 3.1 Lighting Rule (`lighting: "top_left"`) & `UnitHarmony` Shader
- **Key Light:** Screen-space **top-left (`~45°` upper-left)** across every asset category.
  - Upper-left planes of hair crowns, pauldrons, shield rims, sword edges, and floor bevels receive the brightest flat shade.
  - Lower-right planes step cleanly through 1–2 darker flat tones (max 3 shades per material).
- **2-Tier Runtime Unit Shadows (NEVER baked into sprite PNGs):**
  1. **Contact Shadow:** Tight dark grounded pixel ellipse directly beneath `foot_y = 58` (`#1E2333` @ `50%` alpha).
  2. **Skewed Silhouette Cast Shadow:** Angled down-right along the top-left key-light vector (`#1E2333` @ `28–35%` alpha) so units anchor solidly onto the cobblestone plinth.
- **`UnitHarmony` Shader + `ZoneLightingPreset` Resource:**
  - All Layer 3 units receive a lightweight runtime `UnitHarmony` shader driven by a swappable `ZoneLightingPreset` resource: **warm top-left rim light** (`#F7E3AA` subtle edge lift) + **cool slate-olive ambient tint** so sprites blend seamlessly across daylight, twilight, or spire skies without rebaking sprite art.
- **Flip Rule:** Never horizontally flip a final lit sprite without correcting top-left key light and handedness. Generate `SW` enemies natively with `top_left` lighting (only greyscale pose guides may be flipped before generation).

### 3.2 Outline & Pixel Craft Rule
- **Thick Dark Espresso-Black Outer Outline (`#261B1A`):** Every unit sprite uses a continuous, closed `1px` dark espresso-black outer outline (matching `hero_001_ref1_v001.png`).
- **Max 3 Flat Shades Per Material:** Keep internal shading clean and blocky; avoid noisy 1px dithering or soft gradients.
- **Zero Anti-Aliasing & Zero Painterly Blur:** 100% hard-edged square pixels, zero mixels, zero drop shadows.
- **Watermark Hygiene:** Any generation corner watermark (e.g., Gemini sparkle in bottom-right of raw Web Relay PNGs) must be stripped during pipeline extraction before shipping.

---

## 4. Character, Monster, Boss & Environment Visual Specs

### 4.1 Heroes (3) & Skins (3) — `art/characters/<id>/`

> **Originality Guidance:** `hero_001_ref1_v001.png` locks our chunky pixel craft and warm-fantasy palette. On **`card_hero_001`**, future **skins (`hero_001_skin_01`)**, and subsequent heroes (**`hero_002`**, **`hero_003`**), deliberately differentiate hair silhouettes and signature accessories (e.g., a distinct golden sun-emblem clasp, braided hair accents, or bespoke cloak crest on Aurelia's portrait/skin) so every character's silhouette stays unmistakably original.

All standard heroes use **`studio_64` chunky pixel craft** (`64×64` cell, `~40–48` logical px tall, `~2.2–2.6` heads). Battle facing: **`NE`** (3/4 rear-right, lower-left battle position).

| ID | Name & Role | Silhouette & Equipment (`NE` Rear-Right Battle View) | Signature Palette |
|---|---|---|---|
| `hero_001` | **Aurelia, Sunblade Knight** *(Vanguard / Pilot Wave 1 — Approved Anchor)* | Honey-ochre bob with ahoge tuft, weathered slate-teal back cape, antique brass-gold pauldrons & round gold-rimmed shield on left arm, pale ice-steel broadsword with gold crossguard in right hand, warm chestnut boots. | `#4E727C`, `#B88F48`, `#A87F51`, `#9CB4C2` |
| `hero_001_skin_01` | **Dawnforged Royal Guard** *(Skin for `hero_001`)* | Twin side-braids + sun-crest circlet (distinct hair silhouette), ivory-cream & rose-brass ceremonial cloak with sun-emblem back embroidery, kite shield with crimson sun sigil, gilded broadsword. | `#E8E1D3`, `#C98C7A`, `#99353B`, `#E5C470` |
| `hero_002` | **Lyra, Starweave Arcanist** *(Spellcaster)* | Silver-lavender twin-tail hair with brass astrolabe hairpin, deep indigo hooded mantle with split hem and teal-trimmed tassels, tall gilded astrolabe staff held right, floating rune grimoire left. | `#3B4C7D`, `#45C7BE`, `#B88F48`, `#D8D4E6` |
| `hero_002_skin_01` | **Solstice Sun-Scholar** *(Skin for `hero_002`)* | Chestnut braided bun with scholar ribbon, warm saffron-ochre & cream mantle, emerald crystal staff, brass sun-brooch clasp. | `#C98C36`, `#EDE5D1`, `#468C63`, `#66422A` |
| `hero_003` | **Kael, Verdant Strider** *(Ranger / Rogue)* | Short windswept copper hair with feathered leather hood down on shoulders, forest-pine asymmetric short cloak, strapped arrow quiver across back, warm amber scarf, recurve wind-bow in right hand. | `#466E49`, `#CC883B`, `#7A4F33`, `#D6C5A5` |
| `hero_003_skin_01` | **Autumn Gale Stalker** *(Skin for `hero_003`)* | Ash-silver tied ponytail, rust-crimson leaf-hem cloak, bronze shoulder guard, dark wood recurve bow with gold nocks. | `#9E3E33`, `#C48339`, `#4D3932`, `#E5C470` |

### 4.2 Mobs (3) & Boss (1) — `art/monsters/<id>/`

All enemies face **`SW`** (3/4 front-left toward Hero at lower-left) with native **`top_left` key light** and matching chunky `studio_64` pixel craft (max 3 shades per material, `#261B1A` outer outline).

| ID | Name & Role | Silhouette & Proportions | Signature Palette |
|---|---|---|---|
| `mob_001` | **Bramble Goblin Raider** *(Melee Skirmisher / Pilot Wave 1)* | Hunched `~36–42` logical px tall inside `64×64` cell; moss-olive skin, long notched ears, fierce warm-amber eyes, jagged rusted-iron cleaver in right hand, round wood-and-iron buckler on front-left arm, tattered muted-plum loincloth. | `#5A7A3A`, `#8A452B`, `#624380`, `#FFE082` |
| `mob_002` | **Gloomcap Sporeling** *(Ranged Debuffer)* | Compact `~34–38` logical px tall inside `64×64`; wide domed muted-violet mushroom cap with bioluminescent cyan spots, squat cream stalk body, stubby root-feet. | `#624380`, `#45C7BE`, `#D6CEBC`, `#3D2754` |
| `mob_003` | **Ashen Bone-Sentinel** *(Armored Frontline)* | Upright `~42–46` logical px tall inside `64×64`; weathered sandstone-ivory skull with cyan eye-glints, cracked verdigris-bronze heater shield & notched spear, tattered slate waistcloth. | `#D6CEBC`, `#4E727C`, `#8A6843`, `#45C7BE` |
| `boss_001` | **Verdant Golem Warden** *(Sanctuary Boss)* | Towering `~72–88` logical px tall inside a **`128×128` boss canvas** rendered at **`5×` (`640×640` screen px)** with matching `studio_64` chunky pixel block density; broad moss-draped sandstone torso, glowing molten-amber rune core in chest, massive cracked stone fists with teal inlays. | `#A39B8B`, `#547D47`, `#E88B2E`, `#4FA8B5` |

### 4.3 Locked 6-Layer Vertical 9:16 Composition (`1080×1920` · Logical `216×384` · `5×` Scale)

Locked from approved combat mockup **`2e00c7ec.png`**. Every battle scene composes **6 strictly separated layers** at `1080×1920` (`216×384` logical pixel grid, `5×` integer unit scale, `foot_y = 58`):

| Layer | Name | Composition & Technical Specification |
|---|---|---|
| **Layer 0** | **Sky & Clouds** | Swappable vertical gradient sky (daylight cerulean → pale sunlit glow; swappable per biome/act) + semi-pixel drifting clouds. **Strictly NO vanishing-point horizon.** |
| **Layer 1** | **Atmosphere & Floating Debris** | Soft diagonal **top-left golden god rays** (`#F7E3AA`) + subtle pale mist & small floating stone pebbles drifting beneath the diorama plinth. |
| **Layer 2** | **Floating Cutaway 2:1 Diorama Plinth (`env_001`)** | Floating **2:1 isometric diorama plinth** with a **thick stone-and-soil cutaway slab** underneath. **Flat, obstacle-free central cobblestone arena** widened to fit **`3v3`** and **`3v(Boss+2)`** formations cleanly. **L-shaped NW/NE perimeter village framing** (compact cottages, mossy walls, shrubs) kept tightly at the rear edges so combat slots stay 100% unobstructed. |
| **Layer 3** | **Units, Shadows & `UnitHarmony`** | Razor-sharp `studio_64` units (`5×` = `320 px` cell, `foot_y = 58`; `boss_001` / wide VFX `128×128` @ `5×` = `640 px`) with **2-tier shadows** (grounded contact + skewed down-right silhouette) and **`UnitHarmony` shader** (warm top-left rim light + cool slate-olive ambient tint) driven by a reusable **`ZoneLightingPreset`** resource. |
| **Layer 4** | **Bottom Navy-Brass Dock (~24%)** | Lower `~24%` of screen (`y ≈ 1460–1920`): deep **slate-navy textured dock** (`#1A2333` / `#222E42`) with a **low-contrast `2:1` diamond weave** pattern and **antique-brass hairline corner trim** (`#B88F48` / `#E5C470`). |
| **Layer 5** | **Flanking HUD, Cards & Combat Indicators** | **Symmetrical flanking controls:** **Mana crystal** in ornate brass/stone socket (bottom-left) ↔ **crimson wax-seal hourglass `End Turn`** button (bottom-right). **Taller portrait class-tinted card frames** with **empty upper-left cost sockets** centered in the dock, plus crisp world-space **HP bars** and **sword/shield intent icons** on units. |

> **Mandatory Asset Separation Rule:** Never slice a flattened composite mockup into game assets. Author and ship **Sky (Layer 0)**, **Diorama Plinth (`env_001_plinth_v001`)**, **UI Ornaments (`ui_ornaments_v001`)**, **Blank Class-Tinted Card Frames (`ui_card_frames_1x4_v001`)**, and **Card Art Icons (`ui_card_icons_2x2_v001`)** as independent, reusable layers so skies, zones, card rarities, and skill icons swap freely at runtime.

```text
+------------------------------------------+  y = 0    [Layer 0] Swappable Gradient Sky + Semi-Pixel Clouds (No Horizon)
|  TOP HUD / WAVE & BOSS BAR SAFE ZONE     |  (0–220)  [Layer 1] Top-Left Diagonal God Rays
+------------------------------------------+  y = 220
|   [NW/NE L-Shaped Compact Village Rim]   |  (220–500) [Layer 2] Floating Cutaway 2:1 Diorama Plinth
|          [ 3× MOB / BOSS+2 (SW) ]        |  (500–820)           Flat Widened Cobblestone Arena (3v3 & 3v(Boss+2))
|                 [ VFX ]                  |  (820–980) [Layer 3] studio_64 Units (5x) + 2-Tier Shadows + UnitHarmony
|        [ 3× HERO (NE) ]    [ PROP ]      |  (980–1320)
|      [Thick Stone-and-Soil Cutaway]      |  (1320–1460) [Layer 1] Pale Mist + Floating Pebbles Beneath Plinth
+------------------------------------------+  y = 1460  [Layer 4] Deep Slate-Navy Dock (~24%, 2:1 Weave + Brass Trim)
| [Mana]  [Card] [Card] [Card] [Card] [End]|  (1460–1920) [Layer 5] Symmetrical Mana Crystal / Crimson Wax-Seal Hourglass
+------------------------------------------+  y = 1920              + Taller Portrait Class-Tinted Cards (Empty Sockets)
```

| ID | Name | Diorama Plinth Composition (Layer 2) | Lighting Preset (`ZoneLightingPreset`) |
|---|---|---|---|
| `env_001` | **Overgrown Sanctuary** *(Pilot Wave 1)* | Floating cutaway 2:1 isometric cobblestone plaza (`env_001_plinth_v001`), thick layered limestone-and-soil cutaway slab, compact L-shaped NW/NE village cottages & mossy archway framing rear edges, wide flat obstacle-free central arena for `3v3` & `3v(Boss+2)`. | Daylight Cerulean Sky + Warm Top-Left God Rays (`#F7E3AA`) + Cool Slate-Olive Ambient Tint. |
| `env_002` | **Crystalline Spire Terrace** | Floating cutaway 2:1 alabaster-marble citadel slab with carved stone underside, compact L-shaped NW/NE glacier-teal crystal obelisks & balustrades, wide flat inlaid-brass arena floor. | High-Altitude Sky + Crisp Pale-Gold Top-Left Rim + Cool Slate-Blue Ambient Tint. |

---

## 5. Card & HUD Layout Hierarchy (`art/cards/<id>/` & `art/ui/`)

Cards sit centered inside the **Layer 4 Slate-Navy Dock** (lower `~24%` of `1080×1920`), symmetrically flanked by the **Mana crystal socket (left)** and **crimson wax-seal hourglass `End Turn` (right)**.

- **Modular Frame + Icon Separation:** Blank **taller portrait class-tinted card frames** (`ui_card_frames_1x4_v001`) and **card art icons** (`ui_card_icons_2x2_v001`) are authored as separate layers and composited dynamically in Godot.
- **Zero Baked AI Text:** All frames leave upper-left cost sockets, title ribbons, and stat/effect boxes completely blank so Godot renders crisp pixel-font typography and numbers dynamically.
- **Dual-Use Hero Cards (`card_hero_001`..`003`):** Hero Cards always use **front / 3/4-front portrait framing** (since in-battle Hero sprites face `NE` rear-right) and serve **both the Battle Card HUD and the Codex / Collection view**.

### 5.1 Skill Card Hierarchy (`card_skill_*`)
1. **Empty Upper-Left Cost Socket:** Bevelled brass/stone circular socket overlapping the upper-left frame corner for dynamic Mana cost digits.
2. **Taller Portrait Class-Tinted Frame:** Class-tinted & rarity-trimmed antique-brass bevel border (`ui_card_frames_1x4_v001`) with top-left key-light highlight.
3. **Modular Art Window (Upper-Middle):** Swappable pixel-art icon (`ui_card_icons_2x2_v001`) against a dark high-contrast backing.
4. **Blank Title Ribbon & Effect Panel (Lower Third):** Clean dark-slate plate + recessed parchment-slate box for crisp runtime text and sword/shield icon tags.

### 5.2 Hero Card Hierarchy (`card_hero_*` — Battle HUD + Codex / Collection)
1. **Class Sigil Socket (Upper-Left):** Role emblem socket instead of Energy Cost.
2. **Ornate Heroic Brass Frame:** Crown flourish at top center distinguishing Hero Cards from Skill Cards.
3. **Front / 3/4-Front Portrait Bust:** Expressive front-facing pixel portrait matching the sprite's palette while showcasing unique hair/accessory details (sun-emblem clasp, braid accents, eyes).
4. **Blank Nameplate & Stat Footer:** Clean plate for Hero name + split HP/ATK sockets.

---

## 6. Sign-Off Record

- [x] Stage 2 Visual Direction approved by Project Owner.
- [x] Gate A `2/2` approved: `hero_001_ref1_v001.png` (`NE`) + `mob_001_ref1_v001.png` (`SW`).
- [x] True isometric `NE ↔ SW` battle facing pairing & `studio_64` `5×` scale (`foot_y = 58`) locked.
- [x] Cutaway isometric 2:1 diorama + daylight sky + navy-brass UI 6-layer composition locked from approved combat mockup (`2e00c7ec.png`).
- [ ] Gate B (`hero_001` Idle `NE`, `mob_001` Idle `SW`) and modular layer assets (`env_001_plinth_v001`, `ui_ornaments_v001`, `ui_card_frames_1x4_v001`, `ui_card_icons_2x2_v001`) pending PO authorization.
