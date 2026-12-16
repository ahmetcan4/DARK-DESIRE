# DARK DESIRE — BUILD STATUS

- **Godot Version:** `4.8.stable.official.6b1d9928d`
- **Renderer:** `gl_compatibility` (1920x1080 base viewport, `canvas_items` stretch)
- **Resource Import:** VERIFIED (38 `.glb` models, 6 tileable floor `.png` textures, and 15 `.wav` audio files imported cleanly)
- **Linux Headless Validation (`tests/run_qa_suite.gd`):** VERIFIED (67 assertions passed, 0 failures, 0 script/warning errors)
- **OpenGL Visual Rendering & Screenshots (`tests/capture_screenshots.gd`):** VERIFIED (6 PNG screenshots `01_main_menu.png` .. `06_final_arena_azrael.png` captured via Xvfb + Mesa and inspected)
- **Windows x86_64 Export (`build/windows/DARK_DESIRE.exe` + `.pck`):** IMPLEMENTED & EXPORTED (`PE32+ executable (GUI) x86-64, for MS Windows`)
- **Release ZIP Package (`release/DARK_DESIRE_Windows_x64.zip`):** IMPLEMENTED & VERIFIED (contains `DARK_DESIRE.exe`, `DARK_DESIRE.pck`, `README.txt`, `CONTROLS.txt`, `LICENSES_AND_ATTRIBUTION.txt`)
- **Native Windows PC Launch:** NOT TESTED IN CONTAINER (build host is Linux x86_64 without Wine/Windows desktop)
