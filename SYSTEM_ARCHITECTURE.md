# SYSTEM ARCHITECTURE — RUNWAY CITY (GODOT 4.7.2)

## 1. Architectural Overview
Runway City separates simulation state, economic math, business reasoning rules, 3D world representation, and UI presentation into decoupled modules connected through `EventBus.gd`.

## 2. Autoload Singletons (`project.godot`)
| Singleton | Path | Responsibility |
|---|---|---|
| `EventBus` | `res://scripts/core/EventBus.gd` | Global signal bus + programmatic `InputMap` bootstrap |
| `DataManager` | `res://scripts/core/DataManager.gd` | Loads & indexes all JSON datasets (`data/*.json`, `BUSINESS_PRINCIPLE_DATABASE.json`) |
| `GameState` | `res://core/GameState.gd` | Authoritative player profile, cash, debt, inventory, scorecard, mastery, strategy board, flags, ledger |
| `Economy` | `res://core/Economy.gd` | Deterministic seeded macro cycles, district supply/demand, dynamic pricing, saturation, NPC utility model |
| `BusinessReasoningEngine` | `res://scripts/core/BusinessReasoningEngine.gd` | Contextual rules evaluator, delayed consequence queue, diagnostic report generator |
| `BusinessEngine` | `res://scripts/core/BusinessEngine.gd` | Venture lifecycle across 13 sectors, procurement, pricing, CORE/Levers/Multipliers, HR, unit economics |
| `LearningEngine` | `res://scripts/core/LearningEngine.gd` | Mastery tracking, Strategy Board evaluation, experiment validation, dialogue action execution |
| `MissionEngine` | `res://scripts/core/MissionEngine.gd` | Reactive Chapter 1–10 objective evaluator and Free-Play unlock |
| `SaveSystem` | `res://scripts/core/SaveSystem.gd` | Versioned JSON save/load (`user://saves/*.json`) across all simulation modules |
| `AudioManager` | `res://scripts/core/AudioManager.gd` | Ambient loop & SFX playback with headless safety and accessibility mute/volume controls |

## 3. World & Presentation Layers
- **3D Open World (`world/TownMap.gd`, `world/Player.gd`, `world/Vehicle.gd`, `world/NPCAgent.gd`, `world/BuildingPortal.gd`)**:
  - Procedural low-poly geometry with shared materials for low VRAM and >=30 FPS on integrated graphics.
  - Interior stage at `y = -45` allowing instant 0ms doorway entry/exit without reloading the exterior city scene.
  - Day-night sun orbit, dusk streetlamps/window glow, and optional weather particles.
- **UI Layer (`ui/`)**:
  - `MainMenu.gd`: New career customization, save loading, settings, and `DebugMain` launcher.
  - `WorldHUD.gd`: Top status bar, mission tracker, toast notifications, interaction prompt, pause menu, and modal orchestrator.
  - `BusinessHubUI.gd`: 5-tab enterprise control center.
  - `StrategyBoardUI.gd`: Drag-and-drop visual sticky-note canvas with custom `_draw()` relationship lines.
  - `DialogueUI.gd`, `LearningJournalUI.gd`, `CityMapUI.gd`, `DebugMain.gd`.
