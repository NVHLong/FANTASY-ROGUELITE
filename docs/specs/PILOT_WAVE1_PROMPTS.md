# Pilot Wave 1 — Copy-Ready Google Flow / NB3 Prompt Pack (`studio_64` Chunky · `NE ↔ SW`)

**Status:** Gate A COMPLETE (`2/2` Approved: `hero_001_ref1_v001.png` + `mob_001_ref1_v001.png`) · Ready for Gate B Sign-Off  
**Visual Lock:** [ART_DIRECTION.md](../ART_DIRECTION.md) · [ASSET_NAMING.md](../ASSET_NAMING.md)  
**Delivery Mode:** Web Relay (Google Flow Web — avoid `google-flow_studio` MCP until RPC timeout is resolved)

---

## 0. Pilot Gate & Credit Budget (19 NB3 Calls Total · 1 Completed)

Execute strictly in **3 gated checkpoints**:

1. **Gate A (2 calls — 2/2 COMPLETE ✅):**
   - `hero_001_ref1` (`NE`) — **APPROVED** (`art/characters/hero_001/raw/hero_001_ref1_v001.png`).
   - `mob_001_ref1` (`SW`) — **APPROVED** (`art/monsters/mob_001/raw/mob_001_ref1_v001.png`).
2. **Gate B (2 calls — 50% cheaper via `studio_64` `2×4` single-shot!):**
   - `hero_001` Idle `NE` (1 call via `ref2_idle_NE_2x4.png`, all 8 frames in one `4:3 2K` sheet).
   - `mob_001` Idle `SW` (1 call via horizontally flipped `ref2_idle_SE_2x4.png`, all 8 frames in one `4:3 2K` sheet).
3. **Gate C (15 calls):**
   - Remaining combat strips (`hero_001` 4 actions in `NE`, `mob_001` 3 actions in `SW`), `env_001`, `prop_001`, 4 cards, and 2 VFX.

| Asset Group | Asset ID | Deliverables | Facing | Format / Size | NB3 Calls | Status |
|---|---|---|---|---|---:|---|
| Hero Master + Strips | `hero_001` | `ref1` + Idle (`2×4` 8f) + Attack, Skill Cast, Hit, Death (`1×4` each) | `NE` | `1:1 1K` / `4:3 2K` / `16:9 2K` | **6** | `ref1` APPROVED (5 left) |
| Mob Master + Strips | `mob_001` | `ref1` + Idle (`2×4` 8f) + Attack, Hit, Death (`1×4` each) | `SW` | `1:1 1K` / `4:3 2K` / `16:9 2K` | **5** | `ref1` APPROVED (4 left) |
| Environment Arena | `env_001` | Overgrown Sanctuary `9:16` battle background | `iso8` | `9:16 2K` | **1** | Gate C |
| Rigid Prop (`ply2d`) | `prop_001` | Sanctuary Treasure Chest 4-view sheet → slice strip | `4-view` | `16:9 2K` | **1** | Gate C |
| Cards (`hero_001`) | `card_hero_001`, `card_skill_001..003` | 1 Front Hero Card (HUD+Codex) + 3 Skill Cards | `3:4` | `3:4 1K` | **4** | Gate C |
| Reusable VFX | `vfx_slash_001`, `vfx_impact_001` | Sword Slash + Hit Impact (`1×4` 4-frame strips) | `iso8` | `16:9 2K` | **2** | Gate C |
| **Total Pilot Wave 1** | | | | | **19** | **2 Done (Gate A Complete) / 17 Remaining** |

---

## 1. `hero_001` — Aurelia, Sunblade Knight (Facing `NE` · Chunky `studio_64`)

### 1.1 `hero_001` Master Reference (`ref1`) — APPROVED
- **Approved File:** `art/characters/hero_001/raw/hero_001_ref1_v001.png` *(copied from `raw/Female_knight_pixel_art_sprite_df1a1e43.png`; cleaned to `43×45` logical px inside `64×64`, `foot_y = 58`, `5×` display scale = `320 px` cell via `pipeline/processing/clean_ref.py`)*
- **Metadata:** `art/characters/hero_001/metadata.json` (`status: "approved"`)
- **Locked Style Anchor Summary:** Chunky `studio_64` (~40–48 logical px tall, ~2.2–2.6 heads), thick dark espresso-black outer outline (`#261B1A`), max 3 flat shades per material, muted warm-fantasy palette (honey-ochre bob with ahoge tuft, weathered slate-teal back cape, antique brass pauldrons & round gold-rimmed shield on left arm, pale ice-steel broadsword with gold crossguard in right hand, warm chestnut boots), top-left key light, `#FF00FF` magenta background (corner watermark to be stripped by pipeline).

### 1.2 `hero_001` Idle Strip — Single-Shot `2×4` (8 Frames, Gate B)
- **Format:** `4:3`, `2K` (`180×135` virtual grid → `512×64` 8-frame strip via `--archetype studio_64`)
- **Image 1 (Style & Character Lock):** `art/characters/hero_001/raw/hero_001_ref1_v001.png`
- **Image 2 (Exact `NE` Mannequin on Disk):** `.agents/skills/nb3-pixel-character-craft/mannequins/studio_64/iso8/cards/ref2_idle_NE_2x4.png`
- **Save Raw To:** `art/characters/hero_001/idle/ne/raw/hero_001_idle_ne_2x4.png`
- **Final Output:** `art/characters/hero_001/idle/ne/hero_001_idle_ne.png` (`512×64`, `frames: 8`, `fps: 8`, `direction: "NE"`)

```text
Dress ALL 8 greyscale pixel-art mannequin poses in Image 2 (2 rows x 4 columns: Top row = Frames 1-4, Bottom row = Frames 5-8) as the EXACT chunky pixel-art knight character from Image 1 (Aurelia, Sunblade Knight), preserving Image 1's EXACT chunky proportions (~40-48 logical pixels tall, compact ~2.4-head chibi), thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, and muted warm-fantasy palette.

STRICT 2x4 GRID & STYLE LOCK:
- Output a 4:3 image (2 rows x 4 columns = 8 frames) on a 100% flat solid #FF00FF magenta background.
- Match Image 1's chunky square pixel block density inside Image 2's 180x135 2x4 slot grid — ZERO fine sub-pixels, ZERO blur, ZERO anti-aliasing, ZERO magenta halo, ZERO ground shadow, ZERO text, ZERO grid lines, ZERO corner watermark.
- Keep all 8 frames strictly inside their slots with clean magenta separation between rows and columns (no sword tip or shield edge touching an adjacent frame).
- Character consistency: honey-ochre bob with ahoge tuft, weathered slate-teal cape (#6D939B/#4E727C/#344E59), antique brass pauldrons & round gold-rimmed shield on left arm (#E5C470/#B88F48/#7A592D), pale ice-steel broadsword in right hand (#E3F5FA/#9CB4C2/#5B6E7D), warm chestnut boots (#8C5F3C/#66422A/#452B1D).
- Camera & Facing: 2:1 Isometric facing Northeast (NE — 3/4 rear-right combat stance matching Image 1). Consistent TOP-LEFT key light across all 8 frames.
- BACK-3/4 VIEW RULE (NE): Show back of hair/head, side cheek glimpse only as in Image 1, cape back, shield, and sword. ZERO full front face!
- Subtle breathing idle motion following Image 2's gentle 1-2px torso/cape bob with both boots firmly planted.
```

### 1.3 `hero_001` Attack Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 10`, `direction: "NE"`)
- **Image 1:** `art/characters/hero_001/raw/hero_001_ref1_v001.png`
- **Save Raw To:** `art/characters/hero_001/attack/ne/raw/hero_001_attack_ne_h0.png`
- **Final Output:** `art/characters/hero_001/attack/ne/hero_001_attack_ne.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art combat attack sprite strip (1 row x 4 equal horizontal slots) of the EXACT character from Image 1 (Aurelia, Sunblade Knight) slashing diagonally up-right in Northeast (NE, 3/4 rear-right) view.

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Wind-up): Torso coiled slightly back, right arm drawing the pale ice-steel broadsword high behind right shoulder, round gold-rimmed shield tucked tight on left arm.
- Frame 2 (Forward Lunge): Energetic step up-right, torso leaning into the strike, broadsword mid-swing with a crisp 2px pale-steel/gold pixel motion smear.
- Frame 3 (Slash Apex): Full right-arm extension slashing diagonally toward upper-right, slate-teal cape flaring back-left, front boot planted firmly.
- Frame 4 (Follow-through): Controlled recovery back into Image 1's NE rear-right combat guard.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~40-48px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, muted warm-fantasy palette, NE 3/4 rear-right view (NO full front face), and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean magenta gaps between all 4 slots, ZERO ground shadow, ZERO blur, ZERO anti-aliasing, ZERO text, ZERO magenta tint in sword smear.
```

### 1.4 `hero_001` Skill Cast Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 10`, `direction: "NE"`)
- **Image 1:** `art/characters/hero_001/raw/hero_001_ref1_v001.png`
- **Save Raw To:** `art/characters/hero_001/skill_cast/ne/raw/hero_001_skill_cast_ne_h0.png`
- **Final Output:** `art/characters/hero_001/skill_cast/ne/hero_001_skill_cast_ne.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art skill-cast sprite strip (1 row x 4 equal horizontal slots) of the EXACT character from Image 1 (Aurelia, Sunblade Knight) channeling a warm sunlit skill facing Northeast (NE, 3/4 rear-right).

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Raise Blade): Knees braced, broadsword raised vertically at right side, tiny warm-gold pixel glints (#F2C249) at the crossguard.
- Frame 2 (Channel Surge): Broadsword held high overhead, slate-teal cape billowing upward slightly, crisp flat-pixel warm-gold sparks (#FFF9D6/#F2C249) tightly hugging the blade.
- Frame 3 (Release Burst): Hero thrusts broadsword forward toward upper-right in commanding spell release, round shield braced back, bright warm-gold pixel flare at blade tip.
- Frame 4 (Settle): Sparks dissipating cleanly, hero returning to Image 1's poised NE guard stance.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~40-48px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, muted warm-fantasy palette, NE 3/4 rear-right view (NO full front face), and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean magenta gaps between all 4 slots, ZERO ground shadow, ZERO soft bloom, ZERO blur, ZERO anti-aliasing, ZERO text.
```

### 1.5 `hero_001` Hit Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 10`, `direction: "NE"`)
- **Image 1:** `art/characters/hero_001/raw/hero_001_ref1_v001.png`
- **Save Raw To:** `art/characters/hero_001/hit/ne/raw/hero_001_hit_ne_h0.png`
- **Final Output:** `art/characters/hero_001/hit/ne/hero_001_hit_ne.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art hurt/hit-react sprite strip (1 row x 4 equal horizontal slots) of the EXACT character from Image 1 (Aurelia, Sunblade Knight) recoiling from a blow from upper-right while facing Northeast (NE, 3/4 rear-right).

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Impact Recoil): Sharp knockback lean down-left, head jolted back, round shield jolted outward-left.
- Frame 2 (Stagger): Back boot sliding left to catch balance, slate-teal cape whipping down-left, sword pulled wide.
- Frame 3 (Brace Guard): Low sturdy crouch, round shield angled forward-right to stabilize.
- Frame 4 (Recover): Rising back cleanly into Image 1's NE rear-right combat stance.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~40-48px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, muted warm-fantasy palette, NE 3/4 rear-right view, and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean slot separation, ZERO ground shadow, ZERO blur, ZERO anti-aliasing, ZERO text.
```

### 1.6 `hero_001` Death Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 8`, `direction: "NE"`)
- **Image 1:** `art/characters/hero_001/raw/hero_001_ref1_v001.png`
- **Save Raw To:** `art/characters/hero_001/death/ne/raw/hero_001_death_ne_h0.png`
- **Final Output:** `art/characters/hero_001/death/ne/hero_001_death_ne.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art defeat/collapse sprite strip (1 row x 4 equal horizontal slots) of the EXACT character from Image 1 (Aurelia, Sunblade Knight) collapsing in defeat while facing Northeast (NE, 3/4 rear-right).

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Heavy Stagger): Leaning backward-left, shield arm drooping low.
- Frame 2 (Drop to Knee): Falling onto one knee, planting broadsword tip downward for support, head bowed.
- Frame 3 (Collapse): Tipping down onto the ground as round shield rests beside her.
- Frame 4 (Grounded Defeat): Compact resting defeated pose on the ground plane inside the slot, slate-teal cape draped neatly, sword resting flat beside her.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~40-48px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, muted warm-fantasy palette, NE view, and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean slot separation, ZERO ground shadow, ZERO gore, ZERO blur, ZERO anti-aliasing, ZERO text.
```

---

## 2. `mob_001` — Bramble Goblin Raider (Facing `SW` · Chunky `studio_64`)

### 2.1 `mob_001` Master Reference (`ref1`) — APPROVED (Gate A 2/2 ✅)
- **Approved File:** `art/monsters/mob_001/raw/mob_001_ref1_v001.png`
- **Metadata:** `art/monsters/mob_001/metadata.json` (`status: "approved"`, `direction: "SW"`, `battle_pairing: "NE_vs_SW"`)
- **Model / Settings:** `Nano Banana 3` · `1:1` · `1K` · Count: `1` · Thinking: `Medium`
- **Image 1 (Chunky Style Anchor ONLY — match pixel scale/outline/palette mood, draw a goblin):** `art/characters/hero_001/raw/hero_001_ref1_v001.png`

```text
Pure 2D chunky tactical pixel-art fantasy monster sprite matching Image 1's EXACT chunky pixel block size, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, and muted warm-fantasy daylight palette — DO NOT draw a human knight; draw an original goblin enemy creature.

MONSTER DESIGN (Bramble Goblin Raider):
- Proportions: Compact, hunched chunky goblin raider (~36-42 logical pixels tall inside a 64x64 grid — slightly shorter and wider-hunched than the ~44px knight in Image 1).
- Head & Face: Moss-olive skin (#84A656 / #5A7A3A / #374D24), long notched pointed ears angled back, fierce warm-amber pixel eyes (#FFE082), compact scowl, knotted bramble-vine headband.
- Outfit & Palette: Tattered muted plum-violet loincloth and waist sash (#8F68AD / #624380 / #3D2754), rough leather shoulder strap, wrapped brown shin bindings, bare clawed feet.
- Equipment: Holding a chunky jagged rusted-iron cleaver (#BA6743 / #8A452B / #54291B) in its right hand (rear-right) and a round cracked wood-and-iron buckler on its left arm (front-left).
- Camera & Facing: 2:1 isometric 3/4 view facing Southwest (SW — front-left, looking down-left toward the player's hero).
- Lighting & Outline: Consistent TOP-LEFT key light (highlights on upper-left brow, left ear, buckler rim, and cleaver edge); thick closed 1px dark espresso-black outer outline (#261B1A).

STRICT RULES:
- Max 3 flat shading tones per material, crisp square pixel blocks.
- 100% flat solid pure magenta (#FF00FF) background.
- ZERO ground shadow, ZERO anti-aliasing, ZERO blur, ZERO gradients, ZERO text, ZERO corner watermark.
```

### 2.2 `mob_001` Idle Strip — Single-Shot `2×4` (8 Frames, Gate B)
- **Format:** `4:3`, `2K` (`180×135` virtual grid → `512×64`, `frames: 8`, `fps: 8`, `direction: "SW"`, `foot_y = 58`, `5×` display scale = `320 px`)
- **Image 1:** `art/monsters/mob_001/raw/mob_001_ref1_v001.png` *(once approved)*
- **Image 2:** `art/monsters/mob_001/idle/sw/raw/guide_idle_sw_2x4.png` *(horizontally flipped copy of `.agents/skills/nb3-pixel-character-craft/mannequins/studio_64/iso8/cards/ref2_idle_SE_2x4.png`)*
- **Save Raw To:** `art/monsters/mob_001/idle/sw/raw/mob_001_idle_sw_2x4.png`
- **Final Output:** `art/monsters/mob_001/idle/sw/mob_001_idle_sw.png`

> **CRITICAL LIGHTING REMINDER (`SW` Mirrored Guide):** Because `guide_idle_sw_2x4.png` is horizontally mirrored from the canonical `SE` mannequin, **DO NOT let NB3 inherit flipped top-right shading** from Image 2. Explicitly enforce **native screen-space `top_left` key light** (upper-left brow, ear, buckler rim, and cleaver edge lit; lower-right shaded) across all 8 frames!

```text
Generate a 4:3 2K 2x4 (2 rows x 4 columns = 8 frames) crisp chunky pixel-art idle sprite sheet of the EXACT Bramble Goblin Raider from Image 1, following Image 2's 8 slot positions and subtle breathing idle rhythm while preserving Image 1's hunched ~38-42px goblin proportions (do NOT stretch into a human).

STRICT 2x4 GRID & STYLE LOCK:
- Match Image 1's EXACT chunky pixel block density, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, moss-olive skin, muted plum tatters, rusted cleaver, and wood-iron buckler.
- Camera & Facing: 2:1 Isometric facing Southwest (SW — front-left). Strictly maintain TOP-LEFT key light on all 8 frames.
- Gentle hunched idle motion: knees flexing 1-2px, cleaver bobbing lightly, ears twitching subtly, clawed feet firmly planted on a consistent ground baseline.
- 100% flat solid pure magenta (#FF00FF) background, clean magenta gaps between all 8 slots, ZERO ground shadow, ZERO blur, ZERO anti-aliasing, ZERO text.
```

### 2.3 `mob_001` Attack Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 10`, `direction: "SW"`)
- **Image 1:** `art/monsters/mob_001/raw/mob_001_ref1_v001.png`
- **Save Raw To:** `art/monsters/mob_001/attack/sw/raw/mob_001_attack_sw_h0.png`
- **Final Output:** `art/monsters/mob_001/attack/sw/mob_001_attack_sw.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art melee attack sprite strip (1 row x 4 equal horizontal slots) of the EXACT Bramble Goblin Raider from Image 1 slashing toward Southwest (down-left).

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Crouch Wind-up): Goblin coils low, raising the jagged rusted cleaver high overhead, buckler pulled back.
- Frame 2 (Lunging Hack): Forward hop-lunge down-left, cleaver swinging sharply downward with a crisp 2px pale-ivory/amber pixel motion smear.
- Frame 3 (Cleaver Impact): Heavy downward chop follow-through on the left side of the slot, ears pinned back.
- Frame 4 (Recoil): Snapping back into hunched Southwest combat guard with buckler raised.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~36-42px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, SW facing, and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean slot separation, ZERO ground shadow, ZERO blur, ZERO anti-aliasing, ZERO text.
```

### 2.4 `mob_001` Hit Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 10`, `direction: "SW"`)
- **Image 1:** `art/monsters/mob_001/raw/mob_001_ref1_v001.png`
- **Save Raw To:** `art/monsters/mob_001/hit/sw/raw/mob_001_hit_sw_h0.png`
- **Final Output:** `art/monsters/mob_001/hit/sw/mob_001_hit_sw.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art hurt/hit-react sprite strip (1 row x 4 equal horizontal slots) of the EXACT Bramble Goblin Raider from Image 1 recoiling from a blow from down-left while facing Southwest (SW).

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Flinch Back): Sharp jolt upward-right, ears flattened, buckler knocked wide.
- Frame 2 (Stagger): Leaning heavily back on right foot, cleaver arm flailing outward.
- Frame 3 (Scramble): Catching footing in a low crouch, pulling buckler back forward.
- Frame 4 (Recover): Snarling back into standard hunched Southwest guard.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~36-42px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, SW facing, and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean slot separation, ZERO ground shadow, ZERO blur, ZERO anti-aliasing, ZERO text.
```

### 2.5 `mob_001` Death Strip (4 Frames, `1×4`, Gate C)
- **Format:** `16:9`, `2K` (`160×90` virtual grid → `256×64`, `frames: 4`, `fps: 8`, `direction: "SW"`)
- **Image 1:** `art/monsters/mob_001/raw/mob_001_ref1_v001.png`
- **Save Raw To:** `art/monsters/mob_001/death/sw/raw/mob_001_death_sw_h0.png`
- **Final Output:** `art/monsters/mob_001/death/sw/mob_001_death_sw.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art defeat sprite strip (1 row x 4 equal horizontal slots) of the EXACT Bramble Goblin Raider from Image 1 toppling in defeat while facing Southwest (SW).

4-FRAME KEYFRAME SEQUENCE (left to right, consistent ground baseline):
- Frame 1 (Reel Back): Knocked off-balance backward-right, eyes squeezed shut, cleaver slipping.
- Frame 2 (Buckle): Knees buckling outward as buckler drops toward ground.
- Frame 3 (Topple): Falling sideways onto ground plane with ears flopped flat.
- Frame 4 (Defeated Heap): Compact KO heap lying flat inside slot with cleaver and buckler resting beside it.

STRICT STYLE & GRID LOCK:
- Preserve Image 1's EXACT chunky ~36-42px proportions, thick 1px dark espresso-black outer outline (#261B1A), max 3 flat shades per material, SW facing, and TOP-LEFT key light.
- 100% flat solid pure magenta (#FF00FF) background, clean slot separation, ZERO ground shadow, ZERO gore, ZERO blur, ZERO anti-aliasing, ZERO text.
```

---

## 3. `env_001` (Overgrown Sanctuary) & `prop_001` (`ply2d` Treasure Chest) — Gate C

### 3.1 `env_001` — Overgrown Sanctuary Battle Arena (`9:16`)
- **Format:** `9:16`, `2K` → nearest-neighbor scale to `1080×1920` (`art/environments/env_001/env_001.png`; **Primary SoC HD-2D choice:** `360×640` @ `3×` sunlit atmospheric pixel backdrop, or `216×384` @ `5×` for strict 1:1 texel match with `studio_64` units)
- **Save Raw To:** `art/environments/env_001/raw/env_001_raw.png`

```text
Pure 2D tactical pixel-art 9:16 vertical portrait battle arena background (crisp square pixel clusters, zero anti-aliasing, zero painterly blur, zero mixels) in muted warm-fantasy daylight style matching chunky tactical RPG sprites.

SCENE COMPOSITION — OVERGROWN SANCTUARY (2:1 isometric three-quarter view):
- Upper Third (top 27% of frame): Daylight cerulean sky (#8BC4E6) peeking through warm meadow-moss canopy foliage (#8FB55B / #547D47) and a weathered vine-draped limestone archway in the upper-left corner, with soft diagonal warm golden sunlight shafts (#F7E3AA) slanting cleanly from the TOP-LEFT.
- Middle Combat Arena (middle 45% of frame): Open, spacious, uncluttered 2:1 isometric courtyard floor built from sunlit limestone flagstones (#C2BCAA lit, #969487 mid, #5B6161 mortar crevices). Keep the central battle floor calm and low-contrast so foreground chunky characters pop cleanly — place mossy cracks and low ruined stone edges ONLY along the outer perimeter, keeping lower-left Hero (NE) and upper-right Mob (SW) zones completely clear.
- Lower HUD Safe Margin (bottom 28% of frame): Deeper shaded pine-moss terrace ledge (#2C4738) forming a quiet dark visual base behind a bottom card-hand HUD.

STRICT TECHNICAL RULES:
- Consistent screen-space TOP-LEFT key light across stonework, bevels, and foliage.
- Max 3-4 flat hue-shifted pixel tones per surface, clean dark colored pixel outlines on architectural edges, zero soft airbrush gradients, zero depth-of-field blur.
- STRICTLY ZERO characters, ZERO monsters, ZERO treasure chests, ZERO UI cards, ZERO health bars, ZERO text.
```

### 3.2 `prop_001` — Sanctuary Treasure Chest (`ply2d` Rigid Sprite-Stack Prop)
- **Format:** `16:9`, `2K` (`1×4` orthographic sheet on flat solid white, per `sprite-stacking` SKILL.md)
- **Save Raw To:** `art/props/prop_001/raw/prop_001_views.png`
- **Carve Command:**
  ```powershell
  python .agents/skills/sprite-stacking/scripts/views_to_slices.py `
    art/props/prop_001/raw/prop_001_views.png `
    art/props/prop_001/prop_001_slices.png `
    --slices 32 --order reading --top-nose down --shade 0.2 --colours 24 `
    --preview art/props/prop_001/raw/prop_001_check.png
  ```

```text
Chunky pixel art orthographic model sheet of an ornate muted warm-fantasy Sanctuary Treasure Chest (warm chestnut oak planks #8C5F3C/#66422A/#452B1D, domed lid reinforced with 3px antique brass-gold bands #E5C470/#B88F48/#7A592D, bold bioluminescent teal-emerald lockplate clasp #45C7BE on the front, sturdy slate-iron corner brackets #5B6E7D) with rich 3-tone hue-shifted pixel shading (deep cool-shifted shadows, saturated midtones, bright warm top highlights along ridges and edges), bold 3-4px bands/accents, and crisp specular pixels on the brass trim and clasp. Four views in a clean 1x4 horizontal row on a completely flat solid white background:
1. TOP view looking straight down, front clasp pointing DOWN.
2. SIDE view, front clasp pointing LEFT.
3. FRONT view (centered lockplate clasp facing viewer).
4. BACK view (heavy brass hinges centered on back seam).
Strictly orthographic: zero perspective, zero tilt, zero 3/4 angle. Identical scale across all four views so length, width, and height match pixel for pixel, and chest is centered symmetrically in every view. Bold 1px dark espresso-black outline (#261B1A) around each view, solid flat color clusters, max 3 shades per material, zero anti-aliasing, zero soft edges, zero cast ground shadows, zero grid lines, zero text, generous empty white space between views.
```

---

## 4. `hero_001` Cards (4 Cards: 1 Front Hero Card + 3 Skills) — Gate C

> **Dual-Use Hero Card & Zero Baked Text:** `card_hero_001` uses **front / 3/4-front framing** (serving both Battle Card HUD and Codex/Collection view) with original differentiating details (golden sun-emblem clasp + subtle side-braid accent) while preserving Aurelia's approved warm-fantasy palette. All 4 cards leave title/cost/stat plates blank for Godot UI text.

### 4.1 `card_hero_001` — Hero Card: Aurelia, Sunblade Knight (Front / 3/4-Front · HUD + Codex)
- **Format:** `3:4`, `1K` · **Image 1 (Palette & Craft Lock):** `art/characters/hero_001/raw/hero_001_ref1_v001.png`
- **Save Raw To:** `art/cards/card_hero_001/raw/card_hero_001_raw.png`

```text
Crisp 2D chunky tactical pixel-art fantasy Hero Card (3:4 portrait, ~96x128 virtual pixel art grid, hard-edged square pixels, zero anti-aliasing, zero painterly blur, muted warm-fantasy palette matching Image 1).

CARD LAYOUT & CONTENT:
- Ornate Heroic Frame: Antique gold bevelled metal border (#D99B34 main, #F7E394 top-left highlight, #261B1A outer dark outline) with a small sun-crown flourish at top center and a clean blank circular emblem socket in the top-left corner.
- Front / 3/4-Front Portrait Bust (upper 60% of card — dual-use for Battle HUD & Codex/Collection): Expressive 3/4-front pixel-art bust portrait of Aurelia, Sunblade Knight matching Image 1's muted warm-fantasy palette (honey-ochre hair with ahoge tuft AND a distinct thin side-braid accent tucked behind one ear for original silhouette identity, warm amber-gold eyes, antique brass pauldrons, weathered slate-teal cloak fastened with a distinctive golden sun-emblem clasp, pale ice-steel broadsword resting over shoulder) against a bright sunlit Overgrown Sanctuary sky (#8BC4E6) with warm top-left sunbeams (#F7E3AA).
- Lower Plates (bottom 32% of card): Clean blank dark-slate nameplate ribbon (#383D47) above a tidy recessed footer bar with two blank stat pill sockets (left crimson trim, right gold trim).

STRICT RULES:
- Consistent top-left key light across portrait and metallic frame bevels; thick 1px dark espresso-black outline (#261B1A) on portrait silhouette.
- STRICTLY ZERO text, ZERO letters, ZERO numbers, ZERO runes anywhere on the card. Leave nameplate and stat sockets completely blank.
```

### 4.2 `card_skill_001` — Skill Card 1: Sunlit Cleave (Common Attack)
- **Format:** `3:4`, `1K` · **Save Raw To:** `art/cards/card_skill_001/raw/card_skill_001_raw.png`

```text
Crisp 2D chunky tactical pixel-art fantasy Skill Card (3:4 portrait, ~96x128 virtual pixel art grid, hard-edged square pixels, zero anti-aliasing, zero painterly blur).

CARD LAYOUT & CONTENT:
- Common Rarity Frame: Brushed silver-steel bevelled border (#7F8794 main, #BDC4CF top-left highlight, #261B1A outer dark outline) with a blank circular cost orb socket in the top-left corner.
- Illustration Window (upper 58% of card): Dynamic chunky pixel-art action icon of a pale ice-steel broadsword with antique brass crossguard sweeping diagonally across the frame, trailing a bright steel-and-gold pixel slash arc (#FFFFFF core, #DDF2FA mid, #F2C249 sparks) against a deep slate-indigo backdrop (#243C63).
- Lower Plates (bottom 34% of card): Clean blank dark-slate title ribbon (#383D47) above a blank recessed parchment-slate effect box.

STRICT RULES:
- Consistent top-left key light; STRICTLY ZERO text, ZERO letters, ZERO numbers anywhere on the card.
```

### 4.3 `card_skill_002` — Skill Card 2: Aegis of Dawn (Uncommon Defense)
- **Format:** `3:4`, `1K` · **Save Raw To:** `art/cards/card_skill_002/raw/card_skill_002_raw.png`

```text
Crisp 2D chunky tactical pixel-art fantasy Skill Card (3:4 portrait, ~96x128 virtual pixel art grid, hard-edged square pixels, zero anti-aliasing, zero painterly blur).

CARD LAYOUT & CONTENT:
- Uncommon Rarity Frame: Muted emerald-jade bevelled border (#468C63 main, #86CC9E top-left highlight, #1F3328 outer dark outline) with a blank circular cost orb socket in the top-left corner.
- Illustration Window (upper 58% of card): Chunky pixel-art close-up of Aurelia's round antique-brass and slate-teal shield raised diagonally in guard, surrounded by a crisp hexagonal warm-gold and pale-cyan protective barrier ring (#FFF9D6 / #F2C249 / #59D6E6) deflecting pixel sparks against a deep pine-slate backdrop (#1F3328).
- Lower Plates (bottom 34% of card): Clean blank dark-emerald title ribbon (#274534) above a blank recessed parchment-slate effect box.

STRICT RULES:
- Consistent top-left key light; STRICTLY ZERO text, ZERO letters, ZERO numbers anywhere on the card.
```

### 4.4 `card_skill_003` — Skill Card 3: Solar Judgement (Epic Ultimate Skill)
- **Format:** `3:4`, `1K` · **Save Raw To:** `art/cards/card_skill_003/raw/card_skill_003_raw.png`

```text
Crisp 2D chunky tactical pixel-art fantasy Skill Card (3:4 portrait, ~96x128 virtual pixel art grid, hard-edged square pixels, zero anti-aliasing, zero painterly blur).

CARD LAYOUT & CONTENT:
- Epic Rarity Frame: Muted amethyst-violet bevelled border (#7F4EB3 main, #BF96E6 top-left highlight, #301F42 outer dark outline) with antique brass corner accents and a blank circular cost orb socket in the top-left corner.
- Illustration Window (upper 58% of card): Dramatic chunky pixel-art ultimate skill scene of a vertical pillar of radiant warm-gold sunlight (#FFF9D6 core, #F2C249 mid, #CC7429 outer rays) plunging down onto an ice-steel broadsword planted into cracked sanctuary stone, scattering crisp pixel embers against a deep indigo twilight sky (#1E2C47).
- Lower Plates (bottom 34% of card): Clean blank deep-amethyst title ribbon (#42295E) above a blank recessed parchment-slate effect box.

STRICT RULES:
- Consistent top-left key light; ZERO magenta tint; STRICTLY ZERO text, ZERO letters, ZERO numbers anywhere on the card.
```

---

## 5. Reusable Combat VFX (2 Strips, `1×4` 4-Frame Horizontal) — Gate C

### 5.1 `vfx_slash_001` — Sword Slash (4 Frames, `1×4`)
- **Format:** `16:9`, `2K` (`#FF00FF` background, chroma-safe, `128×128` wide VFX cell rendered at `5×` = `640×640` screen px at matching chunky pixel scale, `fps: 14`)
- **Save Raw To:** `art/vfx/vfx_slash_001/raw/vfx_slash_001_h0.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art combat VFX sprite strip (1 row x 4 equal horizontal slots) of a dynamic diagonal Sword Slash arc on a 100% flat solid pure magenta (#FF00FF) background.

4-FRAME VFX PROGRESSION (left to right, centered in each slot):
- Frame 1 (Ignition): Tight curved white-gold pixel glint (#FFFFFF / #FFF9D6) forming at upper-left.
- Frame 2 (Peak Crescent): Bold sweeping diagonal crescent slash wave arcing from upper-left to lower-right — crisp #FFFFFF inner core, gleaming #DDF2FA & #F2C249 mid-band, #7A9EB8 steel-blue outer trail, crisp 1px dark espresso-black outer ink (#261B1A).
- Frame 3 (Trailing Wake): Main crescent thinning into tapered steel-gold pixel ribbons and 4-5 crisp flying spark clusters.
- Frame 4 (Dissipation): Small fading pixel embers and thin silver-gold wisps vanishing cleanly.

STRICT RULES:
- Chunky square pixel blocks matching studio_64 pixel density, max 3-4 flat color bands.
- 100% flat solid pure magenta (#FF00FF) background, clean magenta gaps between all 4 slots.
- ZERO soft alpha glow, ZERO gaussian blur, ZERO anti-aliasing, ZERO characters, ZERO swords, ZERO text, ZERO pink/magenta pixels inside the slash.
```

### 5.2 `vfx_impact_001` — Hit Impact Burst (4 Frames, `1×4`)
- **Format:** `16:9`, `2K` (`#FF00FF` background, chroma-safe, `128×128` wide VFX cell rendered at `5×` = `640×640` screen px at matching chunky pixel scale, `fps: 14`)
- **Save Raw To:** `art/vfx/vfx_impact_001/raw/vfx_impact_001_h0.png`

```text
Generate a 16:9 2K crisp chunky 2D pixel-art combat VFX sprite strip (1 row x 4 equal horizontal slots) of a punchy radial Hit Impact burst on a 100% flat solid pure magenta (#FF00FF) background.

4-FRAME VFX PROGRESSION (left to right, centered in each slot):
- Frame 1 (Core Flash): Compact dazzling white-gold 4-point pixel flash (#FFFFFF core, #FFE07D rim).
- Frame 2 (Shock Burst): Explosive jagged 8-point pixel starburst (#FFFFFF center, #FFE07D inner spikes, #E37836 outer ember tips, crisp 1px #261B1A dark edge) with a broken circular shockwave ring.
- Frame 3 (Spark Scatter): Center opens hollow while sharp golden-orange pixel sparks and angular dust flecks fly radially outward.
- Frame 4 (Fade): Outer spark dots shrinking cleanly to 2x2 pixel embers before disappearing.

STRICT RULES:
- Chunky square pixel blocks matching studio_64 pixel density, max 3-4 flat color bands.
- 100% flat solid pure magenta (#FF00FF) background, clean magenta gaps between all 4 slots.
- ZERO soft airbrush glow, ZERO blur, ZERO anti-aliasing, ZERO characters, ZERO text, ZERO pink/magenta pixels inside the burst.
```

---

## 6. Post-Generation Extraction Reference (`studio_64`)

Once Gate A `mob_001_ref1` is approved and Codex updates `pipeline/manifests/schema.json` to `studio_64`, extract single-shot `2×4` Idle strips with:

```powershell
python -m uv run --with pillow --with numpy .agents/skills/nb3-pixel-character-craft/tools/extract_nb3_strip.py `
  --input art/characters/hero_001/idle/ne/raw/hero_001_idle_ne_2x4.png `
  --archetype studio_64 `
  --output art/characters/hero_001/idle/ne/hero_001_idle_ne.png
```
