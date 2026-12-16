# DARK DESIRE — BUILD STATUS

- **Godot Version:** `4.8.stable.official.6b1d9928d`
- **Renderer:** `gl_compatibility` (1920x1080 base viewport, `canvas_items` stretch)
- **Resource Import:** VERIFIED (35 `.glb` models + 15 `.wav` audio files imported cleanly)
- **Linux Headless Validation (`tests/run_qa_suite.gd`):** VERIFIED (0 failures)
- **OpenGL Visual Rendering & Screenshots (`tests/capture_screenshots.gd`):** VERIFIED (4 PNG screenshots captured & inspected)
- **Windows x86_64 Export (`build/windows/DARK_DESIRE.exe` + `.pck`):** IMPLEMENTED & EXPORTED (`PE32+ executable (GUI) x86-64, for MS Windows`, 100 MB EXE + 1.7 MB PCK)
- **Release ZIP Package (`release/DARK_DESIRE_Windows_x64.zip`):** IMPLEMENTED & VERIFIED
- **Native Windows PC Launch:** NOT TESTED IN CONTAINER (build host is Linux x86_64 without Wine/Windows desktop)
