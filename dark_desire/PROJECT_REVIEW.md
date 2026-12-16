# DARK DESIRE — EXISTING PROJECT AUDIT & REVIEW

**Review Date:** 2026-12-16
**Reviewed Project:** `/app/applet/dark_desire`
**Engine Verified:** Godot Engine `4.8.stable.official.6b1d9928d` (`/opt/godot/godot4`)
**Backup Archive Created:** `/tmp/dark_desire_backup_initial.tar.gz`

---

## 1. Environment & Build Verification
- **Godot 4.8:** Installed at `/opt/godot/godot4` (`4.8.stable.official.6b1d9928d`). Status: **VERIFIED**
- **Windows x64 Export Templates:** Installed in `/root/.local/share/godot/export_templates/4.8.stable/`. Status: **VERIFIED**
- **Xvfb + Mesa OpenGL:** Installed (`xvfb`, `libgl1-mesa-dri`) for real rendered OpenGL screenshot & gameplay checks. Status: **VERIFIED**
- **Blender:** Not installed. 3D assets use a procedural GLTF 2.0 (`.glb`) pipeline (`tools/generate_3d_assets.py`).

## 2. Existing Systems Audit & Identified Gaps

### A. Visual & 3D Asset Quality (NEEDS MAJOR UPGRADE)
- Existing `.glb` models load cleanly, have 16-bone humanoid rigs and 16 animations, and separate default/alt outfits.
- **Deficiencies Found:**
  - Character and enemy silhouettes are overly cylindrical/blocky with basic monochrome materials; faces lack brows/lips/anime shading contrast, and outfits lack layered collars, thigh-high details, sleeves, skirts/capes, and metallic trims.
  - Environment floors are flat untextured boxes (`StandardMaterial3D` single flat color) and all 6 campaign areas share the exact same 64x64 flat square perimeter layout with 8 pillars.
  - MainMenu and CharacterSelect lack architectural stage pedestals, rim lighting, and rich UI styling.

### B. Combat System (`Hitbox.gd`, `Projectile.gd`, `PlayerController.gd`)
- Light combos, heavy launchers, dodge i-frames, block/parry, specials, and ultimates work and deal real `Area3D` damage.
- **Bugs & Deficiencies Found:**
  - **Team Friendly-Fire Bug:** `Hitbox.gd` and `Projectile.gd` only checked `hb.owner_actor != current_damage.attacker`, meaning Enemy A could damage Enemy B during group combat. Fixed needed: strict team check (`player` vs `enemy` group).
  - **Air Combo & Branching:** Air attacks and `L -> L -> H` launcher follow-ups need tighter combo-branching feedback, charged heavy attacks, and clearer visual slash/trail differentiation per character.

### C. Boss AI (`BossBase.gd`)
- All 5 boss models (`boss_malakor`, `boss_vaelora`, `boss_morwen`, `boss_kaelthar`, `boss_azrael`) load and have 3 HP phases.
- **Deficiency Found:** `BossBase.gd` runs the exact same 3-attack rotation (`Cleave -> Shockwave -> 3-orb Fan`) for all 5 bosses. Each boss must receive unique signature behaviors (Malakor bull charge & triple slam, Vaelora blink + summon + radiant spiral, Morwen shadow ambush + targeted thorns, Kaelthar whirlwind + chain pull, Azrael meteor rain + void nova).

### D. World & Level Architecture (`WorldAreaController.gd`)
- **Deficiency Found:** All 6 main areas (`dark_city`, `ancient_temple`, `haunted_forest`, `underground_dungeon`, `demonic_castle`, `final_arena`) share one identical flat 64x64 box layout. Each area needs unique multi-platform/bridge/corridor 3D geometry, procedural stone/tile textures, proper static colliders, and baked `NavigationMesh` support.

### E. UI, Save/Load, and QA Coverage
- `GameHUD.gd` has functional HUD, Tab menu, Dialogue, Pause, Game Over, and Victory screens.
- **Deficiencies Found:**
  - Pause menu only saves to `slot_1` instead of offering Save/Load across `slot_1`, `slot_2`, `slot_3`, and `autosave`.
  - Inventory UI lacks clear equipment stat comparison deltas (`+/- ATK/DEF/HP/CRIT`).
  - `tests/run_qa_suite.gd` did not test: enemy-vs-enemy friendly-fire prevention, all 5 unique boss patterns, all 3 save slots + corrupted save recovery, air juggle / parry / perfect dodge triggers, negative item quantity protection, or all 9 world area loads.

### F. Release Package Requirements
- `release/DARK_DESIRE_Windows_x64.zip` previously bundled `.md` docs instead of the required `README.txt`, `CONTROLS.txt`, and `LICENSES_AND_ATTRIBUTION.txt` alongside `DARK_DESIRE.exe` and `DARK_DESIRE.pck`.

---

## 3. Action Plan
1. Upgrade `tools/generate_3d_assets.py` for sculpted anime silhouettes, expressive faces, distinct couture outfits, detailed weapons, sculpted boss/enemy forms, and richer architectural props, plus procedural textures & toon/rim shader (`shaders/anime_rim.gdshader` / enhanced materials).
2. Fix friendly-fire team checks in `Hitbox.gd` and `Projectile.gd`; enhance `PlayerController.gd` combo branching (`L-L-H` launcher, charged heavy, air combos, parry counter, perfect dodge).
3. Implement 5 distinct boss AI behaviors in `BossBase.gd` and clean Boss Rush reset logic.
4. Build 6 unique multi-level/landmark 3D layouts in `WorldAreaController.gd` with procedural textured floors, ramps/bridges, and obstacle-aware `NavigationMesh`.
5. Upgrade `MainMenu`, `CharacterSelect`, `GameHUD`, and `PauseMenu` (multi-slot Save/Load, stat comparison tooltips, richer UI framing).
6. Expand `tests/run_qa_suite.gd` and `tests/capture_screenshots.gd`, verify 0 failures, rebuild `DARK_DESIRE.exe` + `DARK_DESIRE.pck`, and package `DARK_DESIRE_Windows_x64.zip` with exact required `.txt` files.
