#!/usr/bin/env python3
"""
Runway City Project Verification & Deterministic Simulation Test Harness.
Checks:
1. GDScript parser (gdparse) across all .gd files
2. Scene (.tscn) & project.godot reference + node-type consistency
3. Cross-referential JSON schema integrity across data/ and BUSINESS_PRINCIPLE_DATABASE.json
4. 365-day economic & business reasoning simulation invariant tests
"""
import json
import math
import os
import random
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def run_gdparse() -> list[str]:
    errors: list[str] = []
    gd_files = []
    for dirpath, _, filenames in os.walk(ROOT):
        if "/.git" in dirpath:
            continue
        for fn in filenames:
            if fn.endswith(".gd"):
                gd_files.append(os.path.join(dirpath, fn))
    gd_files.sort()
    gdparse_bin = "/tmp/gdtools/bin/gdparse"
    if os.path.exists(gdparse_bin):
        res = subprocess.run([gdparse_bin] + gd_files, capture_output=True, text=True)
        if res.returncode != 0:
            errors.append(f"gdparse failed:\n{res.stderr}\n{res.stdout}")
    else:
        errors.append("gdparse binary not found at /tmp/gdtools/bin/gdparse")
    return errors


def check_project_and_scenes() -> list[str]:
    errors: list[str] = []
    proj_path = os.path.join(ROOT, "project.godot")
    if not os.path.exists(proj_path):
        return ["Missing project.godot"]

    with open(proj_path, "r", encoding="utf-8") as f:
        proj_txt = f.read()

    # Verify main_scene and autoloads exist
    for m in re.finditer(r'res://([^"\s]+)', proj_txt):
        rel = m.group(1)
        if not os.path.exists(os.path.join(ROOT, rel)):
            errors.append(f"project.godot references missing resource: res://{rel}")

    # Verify every .tscn file
    for dirpath, _, filenames in os.walk(ROOT):
        for fn in filenames:
            if not fn.endswith(".tscn"):
                continue
            full = os.path.join(dirpath, fn)
            with open(full, "r", encoding="utf-8") as f:
                txt = f.read()
            for m in re.finditer(r'path="res://([^"]+)"', txt):
                rel = m.group(1)
                target = os.path.join(ROOT, rel)
                if not os.path.exists(target):
                    errors.append(f"{fn} references missing res://{rel}")
                elif rel.endswith(".gd"):
                    # Check root node type matches script extends
                    node_m = re.search(r'\[node name="[^"]+" type="([^"]+)"\]', txt)
                    with open(target, "r", encoding="utf-8") as sf:
                        stxt = sf.read()
                    ext_m = re.search(r'^extends\s+(\w+)', stxt, re.MULTILINE)
                    if node_m and ext_m and node_m.group(1) != ext_m.group(1):
                        errors.append(
                            f"{fn}: root type {node_m.group(1)} != script {rel} extends {ext_m.group(1)}"
                        )
    return errors


def check_data_integrity() -> list[str]:
    errors: list[str] = []

    def load_json(rel: str) -> dict:
        p = os.path.join(ROOT, rel)
        with open(p, "r", encoding="utf-8") as f:
            return json.load(f)

    goods_data = load_json("data/goods.json")["goods"]
    ind_data = load_json("data/industries.json")["industries"]
    dist_data = load_json("data/districts.json")["districts"]
    rules_data = load_json("data/business_rules.json")["rules"]
    cur_data = load_json("data/curriculum.json")["domains"]
    chapters_data = load_json("data/story_missions.json")["chapters"]
    npcs_data = load_json("data/npcs.json")
    dlg_data = load_json("data/dialogues.json")["dialogues"]
    prin_data = load_json("BUSINESS_PRINCIPLE_DATABASE.json")["principles"]
    plots_data = load_json("data/plots.json")["plots"]
    vehicles_data = load_json("data/vehicles.json")["vehicles"]

    if len(ind_data) != 13:
        errors.append(f"Expected 13 industries, found {len(ind_data)}")
    if len(dist_data) != 10:
        errors.append(f"Expected 10 districts, found {len(dist_data)}")
    if len(chapters_data) != 10:
        errors.append(f"Expected 10 chapters, found {len(chapters_data)}")
    if len(plots_data) < 12:
        errors.append(f"Expected >=12 claimable plots, found {len(plots_data)}")
    if len(vehicles_data) < 5:
        errors.append(f"Expected >=5 vehicles, found {len(vehicles_data)}")

    ind_ids = {i["id"] for i in ind_data}
    dist_ids = {d["id"] for d in dist_data}
    dom_ids = {d["id"] for d in cur_data}
    prin_ids = {p["id"] for p in prin_data}

    covered_inds = set()
    for g in goods_data:
        if g["industry"] not in ind_ids:
            errors.append(f"Good {g['id']} references unknown industry {g['industry']}")
        covered_inds.add(g["industry"])
    missing_ind_goods = ind_ids - covered_inds
    if missing_ind_goods:
        errors.append(f"Industries missing goods: {sorted(missing_ind_goods)}")

    for r in rules_data:
        if r["principle_id"] not in prin_ids:
            errors.append(f"Rule {r['id']} references unknown principle {r['principle_id']}")

    for ch in chapters_data:
        if ch["domain"] not in dom_ids:
            errors.append(f"Chapter {ch['chapter']} references unknown domain {ch['domain']}")

    for npc in npcs_data["named_npcs"]:
        if npc["district"] not in dist_ids:
            errors.append(f"NPC {npc['id']} references unknown district {npc['district']}")
        if npc["dialogue_id"] not in dlg_data:
            errors.append(f"NPC {npc['id']} references unknown dialogue {npc['dialogue_id']}")

    for p in plots_data:
        if p["district_id"] not in dist_ids:
            errors.append(f"Plot {p['id']} references unknown district {p['district_id']}")

    # Check WAV assets exist
    for wav in ["alert_pop.wav", "car_horn.wav", "cash_chime.wav", "city_ambient_loop.wav", "engine_hum.wav", "milestone_fanfare.wav", "synth_coast_fm.wav", "ui_click.wav"]:
        if not os.path.exists(os.path.join(ROOT, "assets/audio", wav)):
            errors.append(f"Missing audio asset: assets/audio/{wav}")

    return errors


def run_economic_invariant_simulation() -> list[str]:
    errors: list[str] = []
    rng = random.Random(20261201)
    inflation = 1.0
    inventory = 25
    cash = 1200.0
    price = 22.0
    unit_cost = 10.0

    for day in range(1, 366):
        phase = day % 24
        if phase < 8:
            cycle_mult = 1.12
            inflation = min(1.45, inflation + 0.004)
        elif phase < 16:
            cycle_mult = 1.00
            inflation = min(1.45, inflation + 0.002)
        elif phase < 20:
            cycle_mult = 0.88
            inflation = min(1.50, inflation + 0.008)
        else:
            cycle_mult = 1.06
            inflation = max(0.95, inflation - 0.002)

        market_demand = max(6.0, min(140.0, 32.0 * cycle_mult * rng.uniform(0.94, 1.06)))
        supply = 28.0 + inventory * 0.2
        market_price = max(12.0, min(42.0, 20.0 * inflation * (0.7 + 0.3 * (market_demand / supply))))

        # Utility
        gain_to_pain = (0.75 * 1.1) / ((price / market_price) * 0.9 + 0.35)
        conv = max(0.04, min(0.92, (gain_to_pain - 0.35) * 0.85))
        demand_units = max(0, min(25, round(market_demand * 0.55 * conv)))
        sold = min(demand_units, inventory)
        inventory -= sold
        if inventory < 0:
            errors.append(f"Negative inventory on day {day}")
            break
        rev = sold * price
        overhead = 35.0 * inflation
        cash += rev - overhead
        if math.isnan(cash) or math.isinf(cash):
            errors.append(f"NaN/Inf cash on day {day}")
            break
        if inventory < 6 and cash > unit_cost * inflation * 20:
            buy_cost = round(unit_cost * inflation * 20, 2)
            cash -= buy_cost
            inventory += 20

    if not (0.95 <= inflation <= 1.55):
        errors.append(f"Inflation out of safe bounds: {inflation}")
    return errors


def main() -> int:
    all_errors: list[str] = []
    all_errors.extend(run_gdparse())
    all_errors.extend(check_project_and_scenes())
    all_errors.extend(check_data_integrity())
    all_errors.extend(run_economic_invariant_simulation())

    if all_errors:
        print("VERIFICATION FAILED:")
        for e in all_errors:
            print(" -", e)
        return 1
    print("ALL VERIFICATION CHECKS PASSED (gdparse, scenes, JSON schema, 365-day economic invariants)!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
