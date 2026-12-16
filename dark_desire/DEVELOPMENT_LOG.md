# DARK DESIRE — DEVELOPMENT LOG

## 2026-12-16 — Initial Production & Visual/Gameplay Upgrade Pass
- **Phase 1–2 (Environment & Core Architecture):** Audited container, installed Godot `4.8.stable.official` + Windows export templates + Xvfb/Mesa. Preserved and structured project under `/app/applet/dark_desire`.
- **Phase 3 (Asset & Texture Upgrade):**
  - Upgraded `tools/generate_3d_assets.py` to generate 38 `.glb` assets: sculpted 21+ anime proportions, layered eyes/lashes/pupils/lips, swept bangs + framing hair, heeled thigh-high boots, 5 heroine default + midnight couture outfits, 12 enemies (8 regular + 4 elites), 5 sculpted bosses with wings/halos/pauldrons, and 11 environment props (`arch_gothic`, `pillar_ruined`, `obelisk_rune`, `tree_haunted`, `brazier_flame`, `crystal_void`, `chest_ornate`, `shrine_healing`, `pedestal_stage`, `house_ruined`, `throne_obsidian`).
  - Added `tools/generate_textures.py` producing 6 tileable `256x256` floor `.png` textures in `assets/materials/`.
- **Phase 4–6 (Combat, Boss AI & World Upgrades):**
  - Fixed critical enemy friendly-fire bug via `_same_team()` group checks in `Hitbox.gd` and `Projectile.gd` plus safe post-add `global_position` initialization in `Projectile.gd`.
  - Upgraded `PlayerController.gd` with branching `L -> H` Rising Launcher, 3-hit air juggle (`air_combo_count`), Air Heavy Slam, hero-unique attack behaviors (`isolde` ranged bolts + AoE heavy, `lilith` chakram finisher, `seraphina` high-speed dash, `freya` high stagger, `kaelen` crimson bleed), and hit-stop/camera-shake impact hooks.
  - Upgraded `BossBase.gd` so all 5 bosses (`boss_malakor`, `boss_vaelora`, `boss_morwen`, `boss_kaelthar`, `boss_azrael`) execute distinct multi-pattern mechanics (Bull Charge, Void Wisp summons, Shadow Ambush + Thorn Eruptions, Frost Chain Pull + Phase 2 Poise Armor, Multi-Meteor Eclipse Rain).
  - Upgraded `WorldAreaController.gd` with textured stone/marble daises, distinct multi-level architectural layouts across all 9 areas, clear central boss combat lanes, `boss_rush` double-transition guards, and warning-free `NavigationMesh` baking (`cell_height = 0.25`, `agent_max_climb = 0.50`).
- **Phase 7 (UI & Safety Polish):**
  - Added `pedestal_stage.glb` and rim/fill lighting to `MainMenu.gd` and `CharacterSelect.gd`.
  - Added Pause Menu multi-slot Save (`slot_1`..`slot_3`) & Load (`autosave`, `slot_1`..`slot_3`), Inventory equipment comparison deltas (`ΔATK`, `ΔDEF`, `ΔHP`), and Forge/Affinity feedback notifications in `GameHUD.gd`.
  - Enforced non-negative item/gold invariants in `GameState.gd` and error-free `JSON.new()` malformed-save handling in `SaveManager.gd`.
- **Phase 8 (QA, Screenshots & Windows Packaging):**
  - Expanded `tests/run_qa_suite.gd` to 67 checks covering all 9 areas, friendly-fire prevention, all 5 heroines, air juggle, dodge/parry, all 5 bosses, quest completion, and multi-slot + corrupt JSON save/load -> `0 failures`.
  - Captured and inspected 6 real OpenGL screenshots (`01_main_menu.png` .. `06_final_arena_azrael.png`) via `Xvfb` + Mesa; fixed mid-arena prop sightlines and platform material texturing after initial inspection, then re-captured and verified clean.
  - Exported Windows x64 `DARK_DESIRE.exe` + `DARK_DESIRE.pck` and packaged `release/DARK_DESIRE_Windows_x64.zip` with `README.txt`, `CONTROLS.txt`, and `LICENSES_AND_ATTRIBUTION.txt`.
