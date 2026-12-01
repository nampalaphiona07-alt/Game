# Runway City — From Zero to Empire (Godot 4.7.2)

An open-world 3D entrepreneurship simulation game built in **Godot 4.7.2**, transforming verified business education principles into interactive city exploration, customer discovery, strategic hypothesis testing, unit economics, supply chains, leadership, and sustainable enterprise growth.

## Quick Start in Godot 4.7.2
1. Open **Godot Engine 4.7.2** (Standard / GDScript).
2. Click **Import**, select `project.godot` in the repository root, and click **Import & Edit**.
3. Press **F5** to play from `res://scenes/ui/MainMenu.tscn`.

A ready-to-extract archive is also included at `RunwayCity_Godot_Project.zip`.

## Controls
- **WASD / Arrow Keys**: Move / Drive (Hold **Shift** to sprint, **Space** to jump or handbrake drift in vehicles)
- **Right-Click Drag**: Orbit camera | **Mouse Wheel**: Zoom
- **E**: Talk to NPCs (BATNA Negotiations & 40s Pitch Sim), lease `FOR LEASE` plots, manage shop / unload trunk, Dock Picker, Payphones, Spray & Tune (`$85`), Import/Export Garage, Dealership, 6 Interiors
- **F**: Board or exit ANY vehicle (fleet OR street sedans!) | **G**: Toggle Ride-Share / Express Freight Vehicle Gigs | **R**: Runway FM Radio | **H**: Horn
- **B**: Business Hub | **T**: Strategy Board & 2x2 Matrix | **M**: Clickable 2D Blueprint Map | **J**: Learning Journal | **Collectibles**: 12 Golden Briefcases, 6 Stunt Ramps, 5-Star Compliance Heat System
- **J**: Learning Journal (Curriculum mastery, reference cards, reflective decision diagnostics)
- **Esc**: Pause & Save Menu

## Verification
Run the workspace validator:
```bash
python3 tools/verify_project.py
```
Run the Godot 4.7.2 headless test suite:
```bash
godot --headless --path . --script res://tests/run_tests.gd
```
