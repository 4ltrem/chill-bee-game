---
author: terry
type: balance
status: proposed
description: Provisional grid-layer values (build version TBD, 0.5 or 0.6) - Langstroth hive $5,000 x 1.5 per extra hive (1 tile, 1 jar / 6 s at base), wild patch on the patch ladder $40 x 1.25 (1 tile, forage for one hive), land in 4-tile plots at $10,000 x 1.8 per plot (counted per biome), jar crates 10 / 25 / 60 jars of truck load, 30 / 75 / 180 jars waiting, $50 / $2,500 / $100,000, with one truck whose load is the sum of the farm's crates; second hive about 5.5 min after the 0.4 slice is maxed, 12 hive lines at about 4.6 h, then about one line per 4 h offline return
---
# Grid layer: land, hive and flower units, jar crate tiers (provisional values)
**Sources:** `GDD.md` (§1 Phase 2-3; §2 intro and "Building the farm"; §3 Tree A, Tree B (Automation, Income side, Deep Frame, Faster Delivery), Tree C First slice and Hive Balance, Capstone "Target run length" and "Charging-speed cap"; §4 Land, Grid & Units; §6 Offline; Glossary "Equal for veterans", "Throughput cap"), `proposals/design/roadmap.md` (§2.3, §3 "0.5:" line), `proposals/design/build-from-start-r2.md` (§2.1 G1-G9, §2.2 R1-R7, §2.4, §2.5, §2.6, §3), `game/scripts/default_config.tres`, `game/scripts/game_config.gd` (by grep), `game/scripts/truck.gd` (crate capacity, by grep), `proposals/balance/0.4-automation-recheck.md` (whole), `proposals/balance/upgrade-max-levels.md`, `proposals/balance/course-ending-balance.md` (floor and rush-gap rows), `proposals/balance/progression-levers.md` (run length, by grep), `proposals/balance/refinery-parameters.md` §2. Model scripts (throwaway): `game/reports/_runs/terry-grid-layer/grid.py` (crate T3 load 50, flowers on), `grid2.py` (final values, flowers on/off).
**Trigger:** orchestrator for the designer, 2026-12-13 (handoff AFK item 4; roadmap §3 "0.5:" line): provisional numbers for the grid layer that follows 0.4 full automation: `LAND_COST_BASE`, `LAND_COST_GROWTH`, `UNIT_COST/PRODUCTION/FOOTPRINT[type][tier]` for hive and flower units (tier 1 at least), `CRATE_TIER_JARS/TRUCK_LOAD/COST[1-3]`. Build version TBD (Gerard is re-layering 0.5/0.6 in parallel); the numbers do not depend on it.

---

## Summary

| Parameter | Proposed | As a formula of I_ref (0.4 end-state income, $1,400/min) | Why (section) |
|---|---|---|---|
| `UNIT_COST[hive][1]` | **$5,000 × 1.5^(n−2)** for the n-th hive (the first is given) | 3.6 min × I_ref × 1.5^(n−2) | Second hive 5.5 min after the slice is maxed; out of reach before full automation (§2.2, §2.4) |
| `UNIT_PRODUCTION[hive][1]` | **1 jar / 6 s at base** (the live `base_seconds_per_jar`), × Tree A | - | The existing hive; 1.0 jar/s at Swarm 10, Flight 10, Heated 5 |
| `UNIT_FOOTPRINT[hive][1..3]` | **1 tile** at every tier | - | Upgrade in place keeps lanes valid (same rule as centrifuge tiers) |
| `UNIT_COST[flower][1]` | **$40 × 1.25^k**, k = patches and flower units owned (the 0.3 ladder continued: unit 7 = $153) | - | Its real cost is the tile (§2.5) |
| `UNIT_PRODUCTION[flower][1]` | **forage for 1 tier-1 hive** (Hive Balance); Health per flower stays the 0.6 key `HABITAT_HEALTH_PER_FLOWER` (slice: +15) | - | One readable rule: one patch feeds one hive |
| `UNIT_FOOTPRINT[flower][1..3]` | **1 tile** | - | |
| Tiers 2-3 (hive / flower), placeholders for the research build | production and forage **×2.5 / ×6**; hive upgrade **$1.0M / $50M × 1.5^m**; flower **20× / 400×** the ladder price | 714 / 35,700 min × I_ref | Priced near the T1 line they replace when research opens (§2.6) |
| `LAND_COST_BASE` / `LAND_COST_GROWTH` | **$10,000 / 1.8** per **4-tile plot**, counted **per biome** | 7.1 min × I_ref × 1.8^k | Land becomes the main cost from line 7 (50%) and 75% by line 13: the push to denser tiers the GDD asks for (§2.3) |
| `CRATE_TIER_TRUCK_LOAD[1..3]` | **10 / 25 / 60 jars**, the truck's load = **sum of the farm's crates** | - | T1 keeps 0.4 exactly; only a pooled load lets "indefinite expansion" sell (§2.1) |
| `CRATE_TIER_JARS[1..3]` | **30 / 75 / 180** (3 × load) | - | Never the bottleneck: a T1 crate needs ≥ 10 + 12 s × 0.926 = 21 |
| `CRATE_TIER_COST[1..3]` | **$50 / $2,500 / $100,000**, flat per crate | 0.04 / 1.8 / 71 min × I_ref | T2 is the first grid buy (+11%, wakes Deep Frame 2-3); T3 waits for hive tiers |

**Extension needed for the check (not in the asked set, flagged):** an extra centrifuge at **0.5 × the hive price at the same count** (`EXTRA_CENTRIFUGE_COST_BASE` $2,500, `_GROWTH` 1.5). At the 0.4 end state one maxed hive saturates one centrifuge (fill 1.0 > chain 0.926 jars/s), so every hive past the first needs its own centrifuge to earn anything (§1, M3).

**Pacing (greedy best-payback buyer from the maxed 0.4 slice, minute 43 of play, idle η 1.0, with flowers):** line 2 at +5.5 min, line 5 at +23 min, line 10 at +2.1 h, line 12 at +4.6 h, line 13 at +6.9 h; waits per line climb 4 → 90 → 141 min. Each capped 4 h offline return at line 12 pays about $2.0M, about 0.8 of the next line.

**Standing checks:** rush gap at 0 / 20 / 50 / 150 Crystals = 1.215 / 1.173 / 1.121 / 1.004 with route-neutral prices; per-biome land adds rush-only cost ΔB, and G(150) stays inside 1.05 for ΔB ≤ 5.3 h (§4.2). **κ: new condition.** The grid makes every line station-bound (chain 0.926 < fill 1.0 jars/s), so a Crystal fill bonus adds no jars unless Crystals also speed the stations; the run model's "J × M" (and so κ = 16 J_ref and "Equal for veterans") holds only if `M` multiplies the whole line (§4.3, Decision 3). Run length: the Meadow tier-1 build-up (about 5-7 production hours) fits inside the stand-in B_N = 24 h (§4.1).

## 1. Assumptions

| # | Assumption | Effect |
|---|---|---|
| M1 | **Start state = the maxed 0.4 slice** (`0.4-automation-recheck.md` §2.2 and Risks): S10 F10 H5 G5 P5, Delivery 4 (GDD), Deep Frame 3, Artisanal 10 ($28/jar), motor and auto-scraper owned, reached at minute 43 of play | The grid layer is priced against this; nothing here depends on the recheck's open decisions except Delivery 4 vs 5 (M7) |
| M2 | **I_ref** = 0.4 end-state income = $28 × min(fill × yield 1.0, chain 0.926, truck 10/12 = 0.833) × 60 = **$1,400/min** | Every cost is also given in minutes of I_ref, so it rescales if I_ref moves |
| M3 | **A line** = a hive, its own centrifuge, a crate and (from the habitat build) a flower. Line rate = min(1.0 fill, 0.926 chain) = 0.926 jars/s. One T1 centrifuge's chain is bottling-bound (0.9 s/jar at Spigot 5 ⇒ ≤ 1.11 jars/s even with a bigger bucket), so sharing a centrifuge adds nothing at the end state | A second hive alone earns 0; the hive is priced with a centrifuge beside it |
| M4 | **One truck, pooled load:** load = Σ `CRATE_TIER_TRUCK_LOAD` over the farm's crates (per biome); trip 12 s (Delivery 4). Truck rate = Σload / 12 | With one T1 crate this is today's truck exactly (10 jars) |
| M5 | **Tiles:** starting grid 4 × 4 = 16 tiles (`GRID_START_W/H` are Bob's, G1; this is a stand-in); a land plot adds one row of 4 tiles. Footprints: hive 1, centrifuge 1, crate 1/2/3, flower 1. The six 0.3 slice patches stay in their fixed slots, off the grid. `MIN_HIVE_SPACING_TILES` ignored (Bob/Patricia; any spacing raises land use) | Line 1 uses 4 tiles; lines 2-3 fit, land from line 4 (from line 6 without flowers) |
| M6 | **Buyer:** greedy best payback (cost / Δincome) over "next line" (with any land it needs) and the next crate upgrade; idle η 1.0 (fully automated) | A min-maxer is at most a little faster; a casual player slower |
| M7 | Faster Delivery max 4 (GDD). With the config's 5 (7.5 s), a T1 crate already carries 1.333 jars/s > chain, crate T2 earns nothing until hive tiers, and I_ref = $1,556/min | Recheck Decision 6 decides it |
| M8 | Offline as coded (raw fill × e, e = 0.5, cap 4 h), summed over hives | Used only for the return-size check |
| M9 | Rush gap and run length use the stand-in table of the earlier reports (T_N = 3 + 69/M, T_R = 2 + 85.5/M, M = 1 + 0.1n) | Same basis as every report since 11-09; the +15% re-derivation is `progression-levers.md` |

**Model extension.** The minute-scale model of the 0.4 recheck is extended from one hive to N lines (M3), with the pooled truck (M4), tiles and land (M5). The hour-scale run model of `refinery-parameters.md` §2 is not rebuilt: the grid layer is placed inside its B term (§4.1), per-biome land is added to the rush gap as a ΔB sensitivity (§4.2), and κ gains a station condition (§4.3).

## 2. Model

### 2.1 Crate tiers and the truck rule

The GDD says each crate tier "holds more jars waiting and makes a bigger truck load", with one truck. Two readings:

| Rule | Truck rate with crates c | For | Against |
|---|---|---|---|
| **Pooled (recommended):** load = sum of all crates' loads | Σload / 12 s | Grows with every line, so "Indefinite Expansion" can always sell; crate tiers are a per-tile density lever (10 / 12.5 / 20 jars per cell) | One more rule to show (the truck's load = the crates' total, on the Sell pill) |
| Best crate sets the load | max(load) / 12 s | Simple | With T3 = 60 the Meadow sale path caps at 5 jars/s (5.4 lines, $8,400/min): every hive past that earns nothing, which breaks Indefinite Expansion |

Tier values are tied to the hive tier they serve: a line's output per 12 s trip is 12 jars (T1 hive max), 30 (T2), 72 (T3); the loads 10 / 25 / 60 are 83% of that, the same truck-to-fill ratio as 0.4 (0.833 / 1.0), so Faster Delivery and Deep Frame keep a job at every tier. Jars waiting = 3 × load (30 / 75 / 180): one load plus a full trip of bottling (12 s × 0.926 = 11 jars at T1) with room to spare; today's crate is unlimited (`truck.gd`:3), so 30 is a new cap, but it binds only when the farm is truck-bound, where income is the truck's either way.

What tier 2 buys at the end state: line 1 goes from the truck (0.833) to the chain (0.926), +11% = +$156/min for $2,500 (payback 16 min; bought at +6.4 min, right after line 2, when it is worth 2 × that). It also wakes Deep Frame 2-3, which the recheck found dead under the GDD truck (chain 0.889 / 0.926 now earn). Because the load is pooled, one T2 crate's +15 jars covers the 0.093 jars/s gap of 13 T1 lines, so the buyer needs T3 only at line 14 (+10.7 h): T3 is for hive tiers, priced for that era (§2.6).

### 2.2 Time to afford, final values, with flowers (`grid2.py ... 1`)

Minutes after the maxed 0.4 slice (minute 43 of play). "Total" = hive + centrifuge (0.5 × hive) + crate T1 $50 + flower + land.

| After (min) | Buy | Total | of which hive | of which land | Wait (min) | Income after ($/min) |
|---|---|---|---|---|---|---|
| 5.5 | line 2 | $7,741 | $5,000 | 0 | 5.5 | 2,800 |
| 6.4 | crate 1 → T2 | $2,500 | - | 0 | 0.9 | 3,111 |
| 10.1 | line 3 | $11,538 | $7,500 | 0 | 3.7 | 4,667 |
| 16.0 | line 4 | $27,223 | $11,250 | $10,000 (plot 1) | 5.8 | 6,223 |
| 23.0 | line 5 | $43,735 | $16,875 | $18,000 | 7.0 | 7,778 |
| 44.5 | line 7 | $115,905 | $37,969 | $58,320 | 12.4 | 10,890 |
| 87.6 (1.5 h) | line 9 | $318,061 | $85,430 | $188,957 | 25.6 | 14,001 |
| 125.7 (2.1 h) | line 10 | $533,526 | $128,145 | $340,122 | 38.1 | 15,557 |
| 273.5 (4.6 h) | line 12 | $1,536,310 | $288,325 | $1,101,996 | 89.8 | 18,668 |
| 414.6 (6.9 h) | line 13 | $2,634,595 | $432,488 | $1,983,593 | 141.1 | 20,224 |
| 639.4 (10.7 h) | line 14 | $4,546,390 | $648,732 | $3,570,467 | 224.8 | 21,700 |
| 644.0 | crate 1 → T3 | $100,000 | - | 0 | 4.6 | 21,780 |

Arithmetic, line 2: $5,000 + $2,500 + $50 + flower 7 ($40 × 1.25^7 = $191) = $7,741, at $1,400/min = 5.5 min. Line 13: hive $5,000 × 1.5^11 = $432,488; centrifuge $216,244; plot 10 $10,000 × 1.8^9 = $1,983,593; with crate and flower $2,634,595, at $18,668/min = 141 min. Income per line rises linearly ($1,556/min each once the truck has slack), costs by 1.5 (units) and 1.8 (land), so the wait grows about 1.6x per line: quick growth in the first hour after automation, then "check back later" waits that match the offline cap (§2.4).

**Without flowers** (if flowers ship in a later build than units; `grid2.py ... 0`): lines take 3 tiles, land starts at line 6, and the curve is faster: line 10 at 1.2 h, line 12 at 2.2 h, line 14 at 3.9 h, line 17 at 11.4 h. Flowers arriving later then add land cost to an existing farm (they need tiles the player has filled): see Risks.

### 2.3 Land

Plot k (k = 0, 1, …) costs $10,000 × 1.8^k for 4 tiles, counted per biome. Land's share of a line's price: 37% at line 4, 50% at line 7, 64% at line 10, 75% at line 13. From line 7 on, space is the main cost, which is GDD §4's "the goal is the most honey production per tile" in numbers: once research tiers exist, an upgrade in place that skips a plot is the better buy (§2.6). Growth 1.8 was picked over 1.6 and 2.0 (`grid.py`): 2.0 pushes line 13 to +12 h, 1.6 makes land matter only after line 10. Per-biome counting means a new biome's first plots are cheap again, which helps the normal route (§4.2).

### 2.4 Gates and the course-ending floor

- **Before full automation.** With no gate, a line ($7,550 without flower) costs 70+ min of the A2 player's $77-107/min income between victory and the scraper, and a second hive sharing the first centrifuge adds at most +23% (chain 0.358 vs fill 0.290 at G2): Artisanal 1-10 (payback 1.5-4 min) and the 0.4 machines win on payback, so the greedy buyer reaches line 2 only after the slice is maxed (minute 43 + 5.5). Price alone keeps the manual harvest at one hive for normal play; a "Needs auto-scraper" gate would make it certain (Decision 5).
- **Course-ending floor** (no victory before a normal Auto-Sell at 14.0 min): the cheapest grid item that adds income early is crate T2 ($2,500); a player at Delivery 0 is fill-bound (0.290 < 0.333) and Faster Delivery 1-4 cost $371 in all, so nothing here can be bought before victory ($449 of patches at about 21 min). Floor kept.
- **Crate T1 $50** is also the start-of-game `CRATE_BUILD_COST` once Build mode opens from the first launch (build-from-start-r2 §3 item 6): about 2 min at the base $24/min. `TIME_TO_CRATE` is to be checked with `STARTING_MONEY` when that build is specced.

### 2.5 Flower units

A wild patch costs $40 × 1.25^k, continuing the 0.3 Habitat ladder (k counts the six slice patches, so the first grid patch is $153 and the 20th $2,776). That is under 3% of any line's price: flowers cost tiles, not money, which keeps the hive-vs-flower choice a layout puzzle. "Production" for a flower unit is **forage**: one tier-1 patch feeds one tier-1 hive under Hive Balance; how much Health a patch gives and how hard an unfed hive lowers it are the habitat build's keys (`HABITAT_HEALTH_PER_FLOWER`, `HIVE_BALANCE_PENALTY`, roadmap §3), re-derived on the raw Health scale then.

### 2.6 Tiers 2-3 (placeholders for the research build)

| Tier | Hive (production, × T1) | Flower (forage, hives fed) | Hive upgrade cost | Flower upgrade cost | Footprint |
|---|---|---|---|---|---|
| 1 Langstroth / wild patch | 1 | 1 | $5,000 × 1.5^(n−2) | $40 × 1.25^k | 1 |
| 2 stacked hive / raised bed | 2.5 | 2.5 | $1,000,000 × 1.5^m | 20 × T1 ladder price | 1 |
| 3 hive tower / vertical garden | 6 | 6 | $50,000,000 × 1.5^m | 400 × T1 ladder price | 1 |

m = units already at that tier. Rationale: T2 is assumed to open near line 12-13 (+5-7 h), where a new T1 line costs $1.5-2.6M for +1 line; a T2 upgrade gives +1.5 lines of bee output on the same tile for $1.0M plus the stations it needs (§Risks), so it beats a plot as land gets dear. T3 is assumed near line 16-17 equivalents (about $5-8M a line); +5 lines for $50M errs slow. These need the research gate and the centrifuge tiers' real capacity before they mean anything; re-derive in the research build.

## 3. Provisional values

| Key | Value | Notes |
|---|---|---|
| `UNIT_COST[hive][1]` | 5000.0, growth 1.5 per extra hive (n = 2 is the first bought) | = build-from-start-r2 `HIVE_BUILD_COST_BASE` / `_GROWTH`; counted per biome |
| `UNIT_PRODUCTION[hive][1]` | 1 jar / 6.0 s at base | live `base_seconds_per_jar`; Tree A multiplies it |
| `UNIT_FOOTPRINT[hive][1..3]` | 1, 1, 1 | |
| `UNIT_PRODUCTION[hive][2..3]` | 2.5×, 6× tier 1 | placeholder |
| `UNIT_COST[hive][2..3]` | 1,000,000 / 50,000,000, growth 1.5 per unit at that tier | placeholder, research build |
| `UNIT_COST[flower][1]` | 40.0 × 1.25^k (k = patches + flower units owned) | continues `patch_base_cost` / `patch_cost_growth` |
| `UNIT_PRODUCTION[flower][1..3]` | forage for 1 / 2.5 / 6 tier-1 hives | Health per flower: habitat build |
| `UNIT_FOOTPRINT[flower][1..3]` | 1, 1, 1 | |
| `UNIT_COST[flower][2..3]` | 20× / 400× the tier-1 ladder price | placeholder |
| `LAND_COST_BASE`, `LAND_COST_GROWTH` | 10000.0, 1.8 per plot of 4 tiles, per biome | plot size = one row of the stand-in 4-wide grid (`LAND_PLOT_TILES` 4, new) |
| `CRATE_TIER_TRUCK_LOAD[1..3]` | 10, 25, 60 jars; truck load = sum over the biome's crates | T1 = live `truck_capacity_jars` |
| `CRATE_TIER_JARS[1..3]` | 30, 75, 180 | today's crate is unlimited |
| `CRATE_TIER_COST[1..3]` | 50, 2,500, 100,000 (upgrade in place, flat per crate) | T1 = `CRATE_BUILD_COST` |
| Extension: `EXTRA_CENTRIFUGE_COST_BASE`, `_GROWTH` | 2500.0, 1.5 (0.5 × hive at the same count) | not in the asked set; needed for M3 |

All are new config keys (Dev panel, placeholders err slow). Every cost scales with I_ref (M2): if Decision 6 of the recheck sets Delivery 5, multiply by 1,556 / 1,400 = 1.11. Re-derive when: the start grid size is measured (Bob), flowers' build is fixed, centrifuge tier capacities exist, research gates are set, and the reference sims give J_ref.

## 4. Standing checks

### 4.1 Target run length (about 66 h to the first Crystal at launch)
The Meadow tier-1 grid (12-13 lines) takes about 4.6-6.9 production hours after the slice, about 5.3-7.6 h of play. In the stand-in run model that is part of B_N = 24 h at M = 1 (units, land, research, flowers, Refinery build), about 20-30% of it, leaving 17-19 h for Alpine, research tiers and the Refinery build. The 66 h target holds if those fit; it is re-checked when the research and habitat builds are priced. Wall-clock: one capped 4 h return pays about $2.0M at line 12 (12 hives × 0.833 raw fill × 0.5 × $28 × 14,400 s), about 0.8 of line 13, so from line 11 on a free player buys roughly one line per return.

### 4.2 Rush gap (G = T_R / T_N)
Route-neutral prices leave the table unchanged. Per-biome land and unit counters make a Meadow-packing rush pay ever-dearer plots while the normal route restarts cheap in Alpine: a rush-only cost ΔB (at M = 1) added to T_R = 2 + (85.5 + ΔB)/M.

| Crystals n | M | T_N (h) | G, ΔB = 0 | G, ΔB = 2 h | G, ΔB = 4 h |
|---|---|---|---|---|---|
| 0 | 1 | 72.00 | 1.215 | 1.243 | 1.271 |
| 20 | 3 | 26.00 | 1.173 | 1.199 | 1.224 |
| 50 | 6 | 14.50 | 1.121 | 1.144 | 1.167 |
| 150 | 16 | 7.31 | 1.004 | 1.021 | 1.038 |

G(150) ≤ 1.05 needs T_R ≤ 7.678 h, so ΔB ≤ (7.678 − 2) × 16 − 85.5 = **5.3 h**. ΔB cannot be measured before a second biome exists (roadmap §2.3: from 0.10); the grid values keep it inside the band if a rush spends at most about 5 h more than the normal route on Meadow land. Range density (build-from-start-r2 §2.5 b) is not modelled: range only sets where a centrifuge may stand, and every line needs its own centrifuge at the end state, so density gives the rush no extra jars per tile.

### 4.3 Throughput cap κ (16 × J_ref)
- **Jar intake changes:** farm intake = lines × 0.926 jars/s = 3,333 jars/h per line (40,000 jars/h at 12 lines), station-bound; κ is in J_ref units, so its value does not change. J_ref (the reference run's intake at charge start) will now be "lines at charge start × 3,333 jars/h" plus Alpine.
- **New condition:** every line is station-bound (fill 1.0 > chain 0.926), so a Crystal bonus that multiplies only the bees' fill adds no jars: a veteran at M = 16 would fill 16 jars/s per hive into a 0.926 jars/s centrifuge. The run model's "M · J" then fails, κ never binds, and the "Equal for veterans" result (G(150) = 1.004) has no basis. It holds if the Crystal multiplier applies to the whole line (fill, spin, bottling and truck trips alike) or if extra centrifuges per hive are priced ÷M. Recommendation: the whole line (Decision 3).
- **Crate tiers** act on the sale path only; the Refinery divert takes jars before the truck (assumption, capstone-machine), so they do not touch κ.

## Risks
- **Bottling caps a centrifuge at about 1.11 jars/s** (0.9 s/jar at Spigot 5), whatever its bucket. Centrifuge tiers 2-3 (2 / 4 / 8 frames) then barely raise throughput (1.01 / 1.06 jars/s at DF3), so "one centrifuge serves many hives" holds only before Tree A is maxed, and hive tiers 2-3 need 2.5-6 centrifuges each. The centrifuge tiers need faster bottling (more spigots) when they are priced.
- **Flowers after units.** If units ship one build before flowers and Hive Balance, a player who filled the grid with 3-tile lines must then buy land for flowers; flower Health rules must not punish an existing farm (habitat build migration, build-from-start-r2 §2.5).
- **Start grid and spacing are stand-ins.** A 3 × 3 start grid or a one-tile hive spacing rule moves land in by 1-2 lines; the curve shape holds, the line numbers shift.
- **Pooled truck UI:** the Sell pill and the truck must show a load that grows with crates; a single 60-jar truck bed may not read at 720 × 1280 (Bob).
- **Early fast stretch:** lines 2-5 come in 23 minutes after automation. Cozy as growth, but it errs fast against "placeholders err slow"; `UNIT_COST[hive][1]` $7,500 moves line 2 to +7.4 min and line 12 out by about 1 h.
- **Offline formula** uses raw fill summed over hives (recheck Decision 5): with stations binding, it should be e × the farm's idle rate.

## Decisions needed from the designer
1. **Truck rule:** one truck whose load is the sum of the farm's crates (recommended; expansion always sells), or the best crate sets the load (Meadow sales cap at 5 jars/s)?
2. **Unit and land values:** accept hive $5,000 × 1.5, land $10,000 × 1.8 per 4-tile plot, crates 10 / 25 / 60 load, 30 / 75 / 180 jars, $50 / $2,500 / $100,000, flower on the patch ladder? Or err slower with a $7,500 hive?
3. **Crystals and stations (κ):** does the Crystal production bonus speed the whole line (recommended; keeps κ and "Equal for veterans" valid) or only the bees' fill (then veterans gain nothing from Crystals once their centrifuges are full)?
4. **Counters per biome or per farm** for land, hives and centrifuges? Per biome recommended (helps the normal route; keeps the rush's extra Meadow cost ΔB ≤ 5.3 h for G(150) ≤ 1.05).
5. **Second-hive gate:** price only (lands after full automation for normal play), or also "Needs auto-scraper" so the manual harvest never covers two hives (ties to roadmap decision 1, Gerard's re-layering)?
6. **Extra centrifuge price:** accept 0.5 × the hive price at the same count ($2,500 × 1.5) as the provisional extension, or have it costed with the centrifuge tiers?
7. **Inputs from others before final:** `GRID_START_W/H` and hive spacing (Bob), which build carries flowers (Gerard), centrifuge tier capacity and bottling (Terry with the centrifuge-tier run), research gates for tiers 2-3, and Faster Delivery 4 vs 5 (recheck Decision 6). Then re-run `grid2.py`.
