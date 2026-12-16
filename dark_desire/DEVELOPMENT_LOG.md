# DARK DESIRE — DEVELOPMENT LOG

## 2026-12-16 — Full Production Build
- **Phase 1–2:** Audited container, installed Godot `4.8.stable.official` + Windows export templates + Xvfb/Mesa. Created clean project structure under `/app/applet/dark_desire`.
- **Phase 3:** Built `tools/generate_3d_assets.py` (35 rigged/animated `.glb` files: 5 heroines x 2 outfits, 8 regular enemies, 4 elites, 5 bosses, 8 environment props) and `tools/generate_audio.py` (5 BGM loops + 10 SFX `.wav`).
- **Phase 4–6:** Implemented `GameEvents`, `LocalizationManager` (EN/TR), `SettingsManager`, `DataRegistry`, `GameState`, `AudioManager`, `SaveManager`, `PlayerController`, `CameraRig`, `Hitbox`/`Hurtbox`/`DamageInfo`/`CombatProjectile`, `EnemyBase`, `BossBase`, `InteractableObject`, and `WorldAreaController`.
- **Phase 7:** Built `MainMenu`, `CharacterSelect`, `SettingsPanel`, and `GameHUD` (vitals, boss bar, combo counter, floating damage, Tab character/inventory/skills/quests/map/affinity overlay, dialogue, pause, game over, victory).
- **Phase 8 (QA & Fix Loop):**
  - Ran `godot4 --headless --import`: 0 errors.
  - Ran `tests/run_qa_suite.gd`: caught 3 GDScript type inference parse errors in `SettingsManager.gd`, `PlayerController.gd`, and `GameHUD.gd`; fixed all 3 and re-ran -> `0 failures`.
  - Captured OpenGL screenshots via `Xvfb` + Mesa; visual inspection caught off-screen text clipping in `CharacterSelect.gd`, `look_at()` ordering in `MainMenu.gd`/`CharacterSelect.gd`, and a hub brazier overlapping the player spawn in `WorldAreaController.gd`. Fixed all 3 and re-captured clean screenshots.
  - Exported `build/windows/DARK_DESIRE.exe` + `DARK_DESIRE.pck` using Godot 4.8's official Windows Desktop template and packaged `release/DARK_DESIRE_Windows_x64.zip`.
