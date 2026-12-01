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
- **E**: Talk to NPCs (including multi-round BATNA Negotiations & 40s Pitch Simulator), lease `FOR LEASE` 3D storefronts, open Street Quick Menu / sweep register / unload trunk at your shop, pick wholesale cargo at Docks, mystery-shop MetroMart, rent billboards, visit Runway Motors Dealership, enter 6 tailored building interiors
- **F**: Board or exit nearby vehicles | **R**: Cycle in-car **Runway FM** radio (`Synth Coast FM` / `Founder Talk Radio`) | **H**: Car horn
- **B**: Business Hub (Launch ventures onto 3D plots across 13 sectors, Cold-Chain, Symbolic vs Free Pilots, Beachhead Focus, Foundation Grants, Co-Founder Equity Splits, Concierge MVP deliveries)
- **T**: Visual Strategy & Brainstorming Board + **2x2 Competitive Positioning Matrix**
- **M**: Interactive 2D Blueprint City Map & Transit | **Corner Minimap Radar** always live in HUD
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
