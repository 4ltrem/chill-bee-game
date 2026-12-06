---
author: terry
type: balance
status: applied
decided: 2026-12-05
decision: Rule accepted (tool rows max 5 with a per-level icon, bee rows up to 10); Spigot Flow back to 5 levels of -14% ($30 x 1.30, $269); Swarm and Flight keep 10; eta measure and recheck in 0.4, after the final
description: One rule for upgrade max levels - set each row's total effect so the income ceilings meet, then pick the level count by what the row shows (5 for tool and station rows with a per-level icon, 10 for bee rows with a counter); applied, Spigot Flow goes back to 5 levels of -14% ($30 x 1.30, $269), using the 5 icons that exist; Auto-Sell 14.0 min, victory 24.8 min and the $120/min post-victory cap unchanged
---
# Upgrade max levels: one rule for every row (0.3, provisional)
**Sources:** `GDD.md` (§3 Tree A/B lines 98-111; Progression Trees "Target run length" line 153; Glossary rows Equal for veterans line 320 and Throughput cap line 339), `proposals/balance/spigot-income-balance.md` (accepted 2026-12-05; summary line 19, §2.1, risks lines 157-165), `proposals/balance/course-ending-balance.md` (player orders), `proposals/balance/refinery-parameters.md` §2 (reused only through the rush-gap rows), `game/scripts/game_config.gd` lines 12-17, 86-120, 128-131 and `game/scripts/default_config.tres` lines 81-94 (uncommitted 12/5 values), `game/scripts/preview_tile.gd` (icon lookup), `_tools/snap_recipes.json` (`upgrade_levels` shots), `game/assets/icons/upgrades/`. Model scripts (throwaway): `game/reports/_runs/terry-max-levels/levels_sim.py`, `cap10_runs.py`.
**Trigger:** Designer, 2026-12-05, after seeing Spigot Flow's 10 levels in play: "what max level should an upgrade have?" Wants one rule for every upgrade; art cost matters (each level has its own icon) and the final turn-in is 12/6.

---

## Summary

**Answer to "why 10?":** the 12/5 report needed Spigot's *total* cut to reach about 70% so the bottling ceiling meets the fill and truck ceilings. The number of levels was not forced: the ceiling depends only on step × max level, so 5 × 14% reaches the same 0.870 jars/s as 10 × 7%. Ten was picked to copy Swarm's level count and cost curve, not for a ceiling reason.

| Option | Max levels (Swarm / Flight / Fork / Gearing / Spigot / Delivery) | Ceilings fill / chain / truck (jars/s) | Post-victory cap | A: Auto-Sell / victory (min) | B / E victory | All useful levels bought by | New icons |
|---|---|---|---|---|---|---|---|
| 0. Live (12/5) | 10 / 10 / 5 / 5 / 10 × 7% / 4 | 0.833 / 0.870 / 0.833 | $120/min | 14.0 / 24.8 | 28.9 / 16.6 | 35.3 min | Spigot 6-10 missing (falls back to the plain icon) |
| **1. Per-row rule, Spigot 5 × 14%, $30 × 1.30 (recommended)** | 10 / 10 / 5 / 5 / **5** / 4 | 0.833 / 0.870 / 0.833 | **$120/min** | **14.0 / 24.8** | 28.6 / 16.0 | 28.8 min | **none** (spigot_flow_1-5 exist) |
| 1a. Same, $30 × 1.18 ($213) | 10 / 10 / 5 / 5 / 5 / 4 | same | $120/min | 13.9 / 24.7 | 27.9 / 16.0 | 27.3 min | none |
| 1c. Same, $30 × 1.45 ($359) | 10 / 10 / 5 / 5 / 5 / 4 | same | $120/min | 14.1 / 24.9 | 29.4 / 16.0 | 30.1 min | none |
| 2. Common cap 5, steps kept | 5 / 5 / 5 / 5 / 5 × 7% / 4 | 0.438 / 0.455 / 0.833 | **$63/min** | 14.0 / 24.8 | 28.9 / 16.6 | 19.6 min, Delivery 3-4 dead | none |
| 3. Common cap 5, Swarm/Flight/Spigot steps doubled, growth squared | 5 / 5 / 5 / 5 / 5 × 14% / 4 | 0.833 / 0.870 / 0.833 | $120/min | 13.3 / **22.8** | 28.2 / 16.3 | 22.1 min | none, but Swarm +30% breaks the GDD's 3-bees-per-level rule |
| 4. Common cap 10, Gearing/Delivery steps halved | 10 / 10 / (5) / 10 × 7.5% / 10 × 7% / 10 × 6% | 0.833 / 0.870 / 0.833 | $120/min | 14.2 / 25.1 | 29.3 / 16.6 | 50.3 min | 15+ (Gearing 6-10 has no gears to add; Delivery 5-10; Spigot 6-10) |

**Recommendation:** Option 1. The rule is "ceiling first, then count": set each row's total effect so the income ceilings meet at the top, then give the row as many levels as it has visible steps (5 for a tool or station row, one icon each; 10 for a bee row, shown by a counter; fewer when the ceiling is reached sooner, as Delivery's 4). Applied today it changes one row: Spigot Flow 10 × −7% → **5 × −14%, $30 × 1.30 ($30, 39, 50, 65, 85 = $269)**. Pacing and post-victory cap are unchanged, it uses the five spigot icons that already exist, and no new art is needed for 12/6.

**Standing checks:** rush gap G at 0 / 20 / 50 / 150 Crystals = 1.215 / 1.173 / 1.121 / 1.004, unchanged for every option (route-neutral Meadow buys). κ unchanged for options 0, 1, 3, 4 (station intake cap stays 0.833 jars/s = 3,000 jars/h); option 2 lowers bee jar intake at max to 0.438 jars/s (1,575 jars/h), which makes the open J_ref check about 1.9x harder (§4.3). Target run length unaffected.

## 1. Assumptions

Live values (uncommitted 12/5, `game_config.gd` / `default_config.tres`):

| Row | Step per level | Max | Cost | Per-level icons |
|---|---|---|---|---|
| Worker Swarm (S) | +15% fill (3 bees of 20) | 10 | $25 × 1.18 | none: one `swarm.png` |
| Flight Endurance (F) | +10% fill | 10 (placeholder; GDD: gets a max level in 0.4) | $15 × 1.15 | none: one `flight.png` |
| Heated Fork | +100% reach | 5 | $40 × 1.22 | `heated_fork_1-5` |
| Gearing (G) | −15% crank turns | 5 | $35 × 1.20 | `gearing_1-5` (the model has 6 gears, so 5 steps) |
| Spigot Flow (P) | −7% bottling | 10 | $30 × 1.18 | `spigot_flow_1-5` only |
| Faster Delivery (D) | −15% trip | 4 | $60 × 1.30 | `faster_delivery_1-4` |
| Auto-Sell, patches | one-time $250; six patches $40 × 1.25 | 1; 6 | | single icons |

| # | Assumption | Effect |
|---|---|---|
| M1 | Same bottleneck model as `spigot-income-balance.md` §1 (A1-A11, C1-C6): income = $3 × η 0.8 × min(fill, chain, truck); fill = (1 + 0.15S)(1 + 0.1F)/6; chain = 4 / (ceil(16(1 − 0.15G))/4 + 12(1 − cut × P)); truck = 10 / (30(1 − 0.15D)) | The sim reproduces the 12/5 numbers exactly (option 0: A 14.0 / 24.8, B 28.9, E 16.6, all maxed at 35.3 min, $120/min) |
| M2 | Players A, B, E and the best-payback buyer as in the 12/5 report (C5, C6) | A is the "today" reference: 14.0 / 24.8 |
| M3 | Heated Fork changes reach only (tap-bound, outside the income model), so its cap is set by art and feel, not ceilings | Fork stays 5 in every option except none |
| M4 | Icon lookup (`preview_tile.gd:18-23`): the row shows `<id>_<level+1>.png` if it exists, else the plain `<id>.png`. A missing level icon is not a crash, but the row then shows the level-0 picture | Live Spigot 6-10 show the plain spigot today |
| M5 | `spigot_widen_per_level` stays 0.1: 1.5x radius at L5, as the existing spigot_flow_1-5 icons were shot | Option 1 needs no re-shot and settles the 12/5 width vote (Decision 3 of that report) |

**Model extension:** none. Every row's step, max level and cost is made a parameter of the same minute-scale model (`levels_sim.py`); no change to the `refinery-parameters.md` §2 hour-scale model.

## 2. Model

### 2.1 What a max level does and does not set

Each row's ceiling depends on its total effect, step × max:

| Ceiling | Formula at max | Needs |
|---|---|---|
| Fill | (1 + 0.15 × 10)(1 + 0.10 × 10)/6 = 2.5 × 2.0 / 6 = **0.833** | Swarm and Flight totals |
| Truck | 10 / (30 × (1 − 0.15 × 4)) = 10 / 12 = **0.833** | Delivery total 60% |
| Chain (G5) | 4 / (1.0 + 12 × (1 − total cut)) ≥ 0.833 → total cut ≥ 0.68 | Spigot total ≥ 68%: 10 × 7% = 70%, or **5 × 14% = 70%** |

Post-victory cap = $3 × 0.8 × 0.833 × 60 = **$120/min** whenever the three ceilings meet.

The level count only sets how finely the total is sliced, which changes (a) how many purchases the row offers, (b) how fast the first levels pay back, and (c) how many icons it needs. With an additive cut, the chain gains more per level as the level rises; halving the count doubles each step:

| Spigot chain at G5, jars/s, by level | L0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 10 × 7% (live) | 0.308 | 0.329 | 0.353 | 0.382 | 0.415 | 0.455 | 0.503 | 0.562 | 0.637 | 0.735 | 0.870 |
| 5 × 14% | 0.308 | 0.353 | 0.415 | 0.503 | 0.637 | 0.870 | | | | | |

The 5-level row hits every second point of the 10-level row; nothing new appears, it is just coarser.

### 2.2 Options

**Option 1 (recommended): per-row rule, only Spigot changes.** Spigot 5 × 14%. The cost growth is the free choice:

| Spigot cost | Levels | Total | A Auto-Sell / victory | B victory | E victory (margin over A's Auto-Sell) | Best-payback buyer maxed |
|---|---|---|---|---|---|---|
| $30 × 1.18 (live curve, cut short) | 30, 35, 41, 49, 58 | $213 | 13.9 / 24.7 | 27.9 | 16.0 (+2.1) | 27.3 min |
| **$30 × 1.30** | **30, 39, 50, 65, 85** | **$269** | **14.0 / 24.8** | **28.6** | **16.0 (+2.0)** | **28.8 min** |
| $30 × 1.45 | 30, 43, 63, 91, 132 | $359 | 14.1 / 24.9 | 29.4 | 16.0 (+1.9) | 30.1 min |

1.30 is the growth that keeps A's 14.0 / 24.8 exactly: A buys Spigot 1-2 for $30 + $39 = $69 against $65 today, and at S3 F2 G1 P2 the chain (4 / (3.5 + 12 × 0.72) = 0.330) is above fill (0.290), so A stays fill-bound at $41.8/min; the extra $4 is 0.1 min, lost in rounding. B returns to its pre-12/5 28.6. No level is dead (the best-payback buyer buys all of them). The ceiling is reached 6.5 minutes sooner than with the 10-level row because there is $432 less to buy.

E (fill upgrades + Spigot 1, then patches) gets faster, 16.6 → 16.0, because its single Spigot level is now a 14% cut and E is chain-bound at that point (fill 0.290 vs chain 4 / (4.0 + 12 × 0.93) = 0.264 → 4 / (4.0 + 12 × 0.86) = 0.279 with 14%). The "no win before a normal Auto-Sell" floor still holds by 2.0 minutes (was 2.6).

**Option 2: one common cap of 5, steps kept.** Swarm and Flight stop at 5, so fill tops out at (1.75)(1.5)/6 = 0.438 jars/s and the post-victory cap drops to $3 × 0.8 × 0.438 × 60 = $63/min, lower than before the 12/5 Spigot fix ($70). Truck reaches 0.438 at Delivery 2, so Delivery 3-4 are dead. Pacing up to victory is unchanged (A only buys S3 F2). It reverses the 12/5 decision's purpose.

**Option 3: common cap 5, steps doubled.** Swarm +30%, Flight +20%, Spigot −14%, costs at growth² so each new level costs about two old ones. Ceilings and the $120/min cap are kept, but each early level now buys twice the fill, so A wins at 22.8 min (−2.0) and Auto-Sell comes at 13.3. Swarm +30% also breaks the GDD rule that one Swarm level is 3 bees of 20 (line 99), which the bee rendering reads. Too much change for 12/6.

**Option 4: one common cap of 10.** Gearing 10 × 7.5% and Delivery 10 × 6% keep the ceilings. Pacing slips slightly (A 14.2 / 25.1) and the best-payback buyer needs 50.3 min to max out. Art: Gearing's model has 6 gears, so levels 6-10 have nothing new to show; Delivery 5-10 and Spigot 6-10 need icons too: 15 or more new level pictures. Heated Fork at 10 would be 11x reach. Not doable for 12/6.

### 2.3 The rule (option 1), stated for future rows

1. **Total first.** Set step × max so the row's ceiling meets the other income ceilings at their maxima (no dead levels at the top, no row that caps the others).
2. **Count by what the row shows.** A tool or station row whose model changes per level (Fork, Gearing, Spigot, Delivery, later Deep Frame, crate tiers) gets **at most 5 levels**, one icon each. A bee row shown by a counter (Swarm, Flight) may have **10**. Fewer is fine when the ceiling is reached sooner (Delivery 4, Deep Frame 3).
3. **Price by payback.** Choose the cost growth so the row's levels pay back in the same range as the row it alternates with, and so the reference player's Auto-Sell and victory times do not move.

Checked against the live rows: Swarm 10, Flight 10, Fork 5, Gearing 5, Delivery 4 all already pass. Only Spigot (10, with 5 icons) fails rule 2. GDD-only rows also pass: Deep Frame 3, Branding 10 (Branding changes the jar label, not a model; if it gets per-level art, rule 2 would make it 5 × +$5).

## 3. Provisional values (option 1)

| Key | Live | Proposed | Notes |
|---|---|---|---|
| `spigot_flow_max_level` | 10 | **5** | |
| `spigot_flow_cut_per_level` | 0.07 | **0.14** | Bottling 3.0 × (1 − 0.14L): 3.0, 2.58, 2.16, 1.74, 1.32, 0.90 s |
| `spigot_flow_base_cost` | 30 | 30 | |
| `spigot_flow_cost_growth` | 1.18 | **1.30** | floor(30 × 1.3^L): 30, 39, 50, 65, 85 = $269 |
| `spigot_widen_per_level` | 0.1 | 0.1 (keep) | 1.5x at L5, matching the shot icons `spigot_flow_1-5` |
| all other rows | | unchanged | |

All are existing config keys (Dev panel). The tests and the GDD Tree B line (106) updated for 10 × 7% on 12/5 would go back to a 5-level row. Values stay provisional for the one-station 0.3 slice and must be re-derived when 0.4 adds carry rate and more centrifuges, and when Branding, the motor and Deep Frame enter the build.

## 4. Standing checks

### 4.1 Target run length (GDD line 153: about 66 h to the first Royal Crystal at launch)
Every option changes only the first 20-50 minutes of a Meadow run and by at most 2 minutes before victory (option 3). Below the hour-scale model's resolution; unaffected. Option 1 moves nothing before victory.

### 4.2 Rush gap (G = T_R / T_N; T_N = 3 + 69/M, T_R = 2 + 85.5/M, M = 1 + 0.1n)

| Crystals n | M | T_N (h) | T_R (h) | G |
|---|---|---|---|---|
| 0 | 1 | 72.00 | 87.50 | 1.215 |
| 20 | 3 | 26.00 | 30.50 | 1.173 |
| 50 | 6 | 14.50 | 16.25 | 1.121 |
| 150 | 16 | 7.31 | 7.34 | 1.004 |

Unchanged for every option: all rows here are Meadow buys at the same price on both routes, so they take the same time off both; with T_R > T_N that can only raise G. At 150 Crystals G = 1.004 is inside the "Equal for veterans" band (0.95-1.05).

### 4.3 Throughput cap κ (16 × J_ref)
- Options 0, 1, 3, 4: bee jar intake at max fill stays 0.833 jars/s; station intake cap 0.833 jars/s = 3,000 jars/h. **κ needs no change.**
- Option 2: max fill (bee jar intake) drops to 0.438 jars/s = 1,575 jars/h per station. κ itself is in J_ref units and route-neutral, so it does not change, but the open check from the 0.2 report (station cap × stations at hour 27 must exceed J_ref) gets 0.833 / 0.438 = 1.9x harder. Another reason against option 2.

## Risks
- **Undoing a decision made the same day.** The 12/5 acceptance put 10 × 7% into config, tests and GDD line 106. Option 1 sends those back to a 5-level row; Quinn's tests that pin max 10 or L10 = 0.9 s must change in the same commit (the L5 = 0.9 s value is new, not the pre-12/5 1.8 s).
- **Bigger steps feel lumpier.** Spigot 4 → 5 lifts the chain by 37% in one buy (0.637 → 0.870). That is a good-feeling buy, but play-tests near the top of the row may see the chain jump past fill at once.
- **E's margin shrinks** from 2.6 to 2.0 minutes (E wins at 16.0, 2.0 min after A's Auto-Sell). The floor holds.
- **η unmeasured**: all times scale as 0.8 / η; ceilings, dead levels and the rule do not depend on it.
- **Ignored per-bucket overhead** (about 7% on the chain, 12/5 report C4) applies equally to 5 × 14% and 10 × 7%.
- **Flight's cap is a placeholder** in both config and GDD ("gains a max level" in 0.4). The rule keeps it at 10 for now; 0.4's carry range may change that.

## Decisions needed from the designer
1. **The rule:** adopt "total effect first, then count by what the row shows" (tool and station rows at most 5 levels, one icon each; bee rows with a counter up to 10; fewer when the ceiling is met sooner)? Or one common cap for every row (option 2 at 5 costs the post-victory cap: $120 → $63/min; option 4 at 10 needs 15+ new icons)?
2. **Spigot Flow for 12/6:** go back to 5 levels of −14% at $30 × 1.30 ($269; times 14.0 / 24.8 kept), or keep the accepted 10 × −7% and let levels 6-10 show the plain spigot icon until new shots exist? A cheaper ($30 × 1.18, victory 24.7) or dearer ($30 × 1.45, 24.9) curve is also possible.
3. **Spigot width:** with 5 levels, keep `spigot_widen_per_level` 0.1 (1.5x at L5, the existing icons), which closes the 12/5 width vote?
4. **Swarm and Flight at 10 with one icon each:** acceptable under the rule (the bee counter shows the level), or should they get per-level art later (then rule 2 would cap them at 5 with doubled steps, option 3, after 12/6)?
5. **Before final values:** measure η in a play-test, and re-derive every cap when 0.4 adds carry rate and multiple centrifuges and when Branding, the motor or Deep Frame enter the build.
