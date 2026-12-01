# GODOT INSTALLATION AND EXPORT GUIDE — RUNWAY CITY

## 1. Opening & Running in Godot 4.7.2
1. Download **Godot Engine 4.7.2 Standard** (GDScript, non-.NET) from `https://godotengine.org/download` or `https://github.com/godotengine/godot/releases/tag/4.7.2-stable`.
2. Extract or clone this repository (or unzip `RunwayCity_Godot_Project.zip`).
3. Launch Godot 4.7.2 -> click **Import** -> select `project.godot` inside the repository root -> click **Import & Edit**.
4. Press **F5** (Play Project) to launch `res://scenes/ui/MainMenu.tscn`.

## 2. Running the Automated Headless Test Suite
From a terminal inside the project root:
```bash
godot --headless --path . --script res://tests/run_tests.gd
```
Expected output: all assertions pass with exit code `0`.

You can also run the Python verification script anytime:
```bash
python3 tools/verify_project.py
```

## 3. Exporting Windows Desktop & Web Builds
`export_presets.cfg` is pre-configured with two production presets:
- **Preset 0 — Windows Desktop (`builds/windows/RunwayCity.exe`)**
- **Preset 1 — Web (`builds/web/index.html`)**

To export:
1. In Godot 4.7.2: **Editor -> Manage Export Templates -> Download and Install** (for `4.7.2-stable`).
2. **Project -> Export...** -> select **Windows Desktop** or **Web** -> click **Export Project**.
3. Or via CLI:
   ```bash
   mkdir -p builds/windows builds/web
   godot --headless --path . --export-release "Windows Desktop" builds/windows/RunwayCity.exe
   godot --headless --path . --export-release "Web" builds/web/index.html
   ```
