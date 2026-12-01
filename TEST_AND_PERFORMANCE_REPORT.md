# TEST AND PERFORMANCE REPORT — RUNWAY CITY

## 1. Automated Verification Executed in Workspace
The following automated checks were executed directly against the repository files using `tools/verify_project.py` and `gdtoolkit` (`gdparse 4.5.0`):

1. **GDScript Syntax Parsing (`gdparse`)**:
   - Scope: All `.gd` scripts (`core/*.gd`, `scripts/core/*.gd`, `world/*.gd`, `ui/*.gd`, `tests/*.gd`).
   - Result: **PASS — 0 parser errors**.
2. **Scene & Resource Integrity (`check_project_and_scenes`)**:
   - Scope: `project.godot` (`main_scene` + 10 autoloads) and all `.tscn` scene files (`MainMenu.tscn`, `WorldHUD.tscn`, `TownMap.tscn`, `DebugMain.tscn`, `TestSuite.tscn`).
   - Result: **PASS** — every `res://` reference exists and every scene root node type matches its script's `extends` class.
3. **JSON Schema & Cross-Referential Integrity (`check_data_integrity`)**:
   - Verified 13 industries, >=15 goods covering all 13 industries, 10 districts, 10 storyline chapters, 10 reasoning rules linked to `BUSINESS_PRINCIPLE_DATABASE.json`, named NPCs linked to valid districts and dialogues, and all 5 WAV audio files.
   - Result: **PASS**.
4. **365-Day Deterministic Economic & Invariant Simulation (`run_economic_invariant_simulation`)**:
   - Verified macro cycle transitions, inflation bounds (`[0.95, 1.50]`), Gain-to-Pain utility conversion, zero negative inventory across 365 days, and zero `NaN`/`Inf` cash states.
   - Result: **PASS**.

## 2. In-Engine Godot 4.7.2 Test Suite (Ready to Run)
- **Headless CLI Suite (`tests/run_tests.gd`)**: Tests DataManager integrity, deterministic economy replay, unvalidated vs. customer-discovery-validated demand multipliers, anti-exploit spending/withdrawal guards, 120-day inventory stability, Levers/Multipliers/HR mechanics, and `SaveSystem` JSON round-trip.
  - Run command:
    `godot --headless --path . --script res://tests/run_tests.gd`
- **Interactive Diagnostics Console (`ui/DebugMain.tscn`)**: Accessible directly from the Main Menu button *"Developer Simulation & Diagnostics"* for 60-day live economic & rule verification inside Godot.

## 3. Performance Architecture & Environment Limitation Disclosure
- **Target Hardware Design (16 GB RAM / Integrated GPU >= 30 FPS)**:
  - Uses Godot `GL Compatibility` renderer (`project.godot`) for broad integrated-GPU compatibility.
  - Procedural low-poly box/capsule/cylinder primitives with minimal draw-call overhead, `far = 260.0` camera culling, configurable `npc_budget` (default 24 citizens), toggleable shadows (`graphics_quality`), and toggleable rain particles (`weather_enabled`).
- **Measured Hardware Limitation in Build Sandbox**:
  - The Linux build sandbox permits outbound network access only to `github.com`, `codeload.github.com`, `api.github.com`, `registry.npmjs.org`, `pypi.org`, and `files.pythonhosted.org`. Binary Godot release assets redirect to `release-assets.githubusercontent.com`, which is blocked in the sandbox. Consequently, live GPU frame-rate profiling and binary export compilation (Windows `.exe` and Web HTML5) could not be executed inside the sandbox and must be executed locally in Godot 4.7.2 using the instructions in `GODOT_INSTALLATION_AND_EXPORT_GUIDE.md`.
