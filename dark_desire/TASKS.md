# DARK DESIRE — MASTER TASK TRACKER

Status Legend: `NOT STARTED` | `IN PROGRESS` | `IMPLEMENTED` | `TESTED` | `VERIFIED` | `BLOCKED`

| Phase | Task | Status | Notes |
|---|---|---|---|
| 1 | Environment audit & Godot 4.8 + export templates setup | VERIFIED | Godot 4.8.stable + Windows templates + Xvfb/Mesa installed |
| 2 | Godot project structure, `project.godot`, autoloads, input map | VERIFIED | Clean modular architecture in `/app/applet/dark_desire` |
| 3 | Procedural 3D `.glb` characters (5x2 outfits), enemies (8+4), bosses (5), props (8) | VERIFIED | All 35 `.glb` rigged assets imported cleanly into Godot 4.8 |
| 3 | Procedural `.wav` BGM (5 tracks) & SFX (10 effects) | VERIFIED | Imported and wired to `AudioManager` |
| 4 | Third-person player controller, camera, lock-on, hit-stop, shake | VERIFIED | Tested in `WorldArea.tscn` |
| 5 | Advanced combat system (combos, launcher, air juggle, parry, perfect dodge, specials, ultimate) | VERIFIED | Verified via `run_qa_suite.gd` (Hitbox -> Hurtbox damage, Ultimate AoE) |
| 6 | Enemy AI (8 regular, 4 elites) & 5 multi-phase Bosses | VERIFIED | Spawn, NavigationAgent3D, phases, stagger, kill rewards verified |
| 7 | Hub + 6 distinct 3D world areas + Training Arena + Boss Rush | VERIFIED | Hub & Ashenspire rendered & screenshot-verified; all 9 area configs active |
| 8 | Story, main/side quests, mature consensual romance/affinity system | VERIFIED | 6 main + 2 side quests + 5 character affinity arcs (EN & TR) |
| 9 | Inventory, Equipment stats, Skill Trees, XP/Leveling, Crafting/Upgrades | VERIFIED | Stat recalculation & SP deduction tested in `run_qa_suite.gd` |
| 10 | Full Anime UI (Menus, HUD, Char Select, Tab Menu, Map, Settings) | VERIFIED | Main Menu, Char Select, Hub HUD, Boss HUD visually verified via OpenGL screenshots |
| 11 | Save/Load system (3 slots + autosave + settings persistence) | VERIFIED | Full Save -> Reset -> Reload state preservation passed |
| 12 | Optimization presets (Low/Med/High, VSync, FPS cap, Shadows, Effects) | VERIFIED | `gl_compatibility` renderer with dynamic quality presets |
| 13 | Automated QA suite, headless validation & OpenGL screenshot capture | VERIFIED | 0 failures in `run_qa_suite.gd`; 4 real PNG screenshots inspected |
| 14 | Windows 64-bit export (`DARK_DESIRE.exe` + `.pck`) & Release ZIP | TESTED | Exported PE32+ Windows x64 EXE + PCK + ZIP; Windows runtime launch unverified on Linux host |
