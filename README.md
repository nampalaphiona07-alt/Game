# Runway City — From Zero to Empire (Godot 4.7.2)

An open-world 3D entrepreneurship simulation game built in **Godot 4.7.2**, transforming verified business education principles into interactive city exploration, customer discovery, strategic hypothesis testing, unit economics, supply chains, leadership, and sustainable enterprise growth.

## Quick Start in Godot 4.7.2
1. Open **Godot Engine 4.7.2** (Standard / GDScript).
2. Click **Import**, select `project.godot` in the repository root, and click **Import & Edit**.
3. Press **F5** to play from `res://scenes/ui/MainMenu.tscn`.

A ready-to-extract archive is also included at `RunwayCity_Godot_Project.zip`.

## Controls
- **WASD / Arrow Keys**: Move (Hold **Shift** to sprint, **Space** to jump)
- **Right-Click Drag**: Orbit camera | **Mouse Wheel**: Zoom
- **E**: Talk to NPCs, enter/exit buildings, use interior terminals, rest at Oakwood Loft
- **F**: Board or exit nearby vehicles (`Volt E-Scooter`, `Meridian Cargo Van`)
- **B**: Business Hub (Launch ventures across 13 sectors, Pricing, Unit Economics, Procurement, CORE/Levers/Multipliers, Team)
- **T**: Visual Strategy & Brainstorming Board (Draggable sticky notes, links, hypothesis experiments, Mentor feedback)
- **M**: City District Map & Transit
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
