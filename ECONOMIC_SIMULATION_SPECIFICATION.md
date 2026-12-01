# ECONOMIC SIMULATION SPECIFICATION — RUNWAY CITY

## 1. Design Principles
- **Persistent & Independent**: `core/Economy.gd` advances district supply, demand, inflation, wages, transport costs, and rival pricing daily regardless of whether the player trades.
- **Deterministic Replayability**: Seeded `RandomNumberGenerator` (`economy_seed = 20261201`) enables exact reproducible testing across 120-day and 365-day horizons.
- **Strict Accounting Invariants**:
  - Inventory quantities are integers clamped `>= 0`; sales never exceed available stock.
  - Personal cash cannot go negative on voluntary purchases; `NaN` and `Inf` are rejected.
  - Zero real-money trading, gambling, or speculative loot mechanics.

## 2. Macroeconomic State Machine
Each day cycles deterministically through four phases (`expansion`, `steady`, `turbulence`, `recovery`), plus a scripted **Chapter 7 Supply & Inflation Turbulence Window** (Days 10–13):
- `cycle_demand_multiplier`: `1.12` (expansion), `1.00` (steady), `0.88` (turbulence), `1.06` (recovery).
- `inflation_index`: Bounded within `[0.95, 1.50]`.
- `wage_index`: `1.0 + (inflation_index - 1.0) * 0.65`.
- `transport_cost_index`: `1.28` during active supply shocks, otherwise `1.0 + (inflation_index - 1.0) * 0.85`.

## 3. District Market & Price Discovery
For every `(district_id, good_id)` pair:
- `demand = clamp(26.0 * foot_traffic * segment_match * seasonality * cycle_demand_multiplier * noise, 6.0, 140.0)`
- `supply = max(4.0, rival_supply * shock_factor + player_extra_supply)`
- `market_price = clamp(base_price * inflation_index * (0.7 + 0.3 * (demand / supply)), 0.65 * base_price, 1.95 * base_price)`
- `saturation = clamp(supply / (demand * 1.35), 0.05, 0.95)`

## 4. Utility-Based Customer Purchasing Model
`Economy.calculate_npc_purchase_utility()` computes:
- `pain_relief = (quality / 100.0) * (1.0 + pain_match_bonus)`
- `trust_factor = 0.65 + 0.55 * (reputation / 100.0)`
- `conv_factor = 0.75 + 0.45 * convenience`
- `price_friction = max(0.2, (price / market_price) * (0.55 + 0.65 * price_sensitivity))`
- `gain_to_pain = (pain_relief * trust_factor * conv_factor) / (price_friction + 0.35)`
- `conversion_prob = clamp((gain_to_pain - 0.35) * 0.85, 0.04, 0.92)`

## 5. Unit Economics & Runway Formulas
- `unit_margin = price - unit_cost`
- `break_even_units = ceil(daily_fixed / max(0.5, unit_margin))`
- `CAC = daily_marketing / max(1.0, units_sold * 0.65)` (baseline organic `4.50` when unadvertised)
- `LTV = max(0.5, unit_margin) * (1.5 + 3.5 * (satisfaction / 100.0)) * ltv_multiplier`
- `runway_days = max(0, business_cash / max(1.0, daily_fixed))`
