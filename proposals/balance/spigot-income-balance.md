---
author: terry
type: balance
status: applied
decided: 2026-12-05
decision: Spigot row accepted (10 levels of -7%, $30 x 1.18; level count superseded the same day by upgrade-max-levels.md: 5 levels of -14%, $30 x 1.30) and income values written into the GDD as provisional; spigot width per level goes to the Design Votes page
description: Spigot Flow re-tuned to 10 levels of -7% bottling ($30 x 1.18, $701 in all) so the bottling ceiling meets the fill and truck ceilings; income side kept at $3 per jar, 6 s per jar and a 40 s harvest cycle per hive; course-ending pacing unchanged (Auto-Sell 14.0 min, victory 24.8 min)
---
# Spigot Flow levels and costs, and the income side of the economy (0.3, provisional)
**Sources:** `GDD.md` (§2 Stage 2-3 lines 70-93; §3 Tree A/B lines 95-110; Progression Trees "Target run length" line 152; Glossary rows Equal for veterans and Throughput cap), `README.md` (Outstanding TBDs, Economy & Numbers), `proposals/balance/course-ending-balance.md`, `proposals/balance/first-automation-values.md` (model A10, assumptions A1-A11, §4.2 rush-gap table), `proposals/balance/refinery-parameters.md` (§2 run model, reused only through the rush-gap and κ rows of the two reports above), `game/scripts/default_config.tres`, `game/scripts/game_config.gd`, `game/scripts/centrifuge.gd` (bottling, state machine), `game/scripts/economy.gd` (rows, cost rounding), `game/scripts/hive.gd` (fill). Model scripts (throwaway): `game/reports/_runs/terry-spigot-income/spigot_sim.py`, `income_sens.py`.
**Trigger:** Orchestrator for the designer, 2026-12-05: close two README TBDs now rather than after the 12/6 final: (1) Spigot Flow levels and costs (0.2.1 placeholders), (2) the income side: base jar price, bee fill rate, harvest cycle time. Keep the course-ending pacing unless the numbers show it breaks. Gearing does not speed bottling (decided 2026-11-09).

---

## Summary

| Config key | Live (0.3.5) | Proposed | Why |
|---|---|---|---|
| `spigot_flow_max_level` | 5 | **10** | Live row tops out at a 0.488 jars/s chain; fill and truck reach 0.833. Ten levels let the three ceilings meet |
| `spigot_flow_cut_per_level` | 0.08 | **0.07** | Bottling 3.0 → 0.9 s per jar at L10; chain cap 0.870 jars/s at Gearing 5 (just above fill and truck 0.833) |
| `spigot_flow_base_cost` | $30 | **$30** (unchanged) | First level still comes at about minute 4 |
| `spigot_flow_cost_growth` | 1.20 | **1.18** | Same curve as Swarm, the row it alternates with. Costs $30, 35, 41, 49, 58, 68, 80, 95, 112, 133 = **$701** |
| `spigot_widen_per_level` (visual) | 0.1 | 0.05 suggested | Keeps the L-max spigot at 1.5x radius. A visual number: goes to the Design Votes page (Decision 3) |
| `sale_value_per_jar` | $3 | **$3** (keep) | The course-ending pacing is calibrated on it; every time scales as 3 / price |
| `base_seconds_per_jar` | 6.0 | **6.0** (keep) | A hive (10 jars) fills in 60 s; the base chain clears it in 40 s (1.5x headroom) |
| `bottling_seconds_per_jar` | 3.0 | **3.0** (keep) | With 16 crank turns, sets the 16 s bucket and the 40 s harvest cycle |

| Player (η = 0.8) | Auto-Sell live → proposed | Victory live → proposed |
|---|---|---|
| A. Normal (upgrades to Auto-Sell, then patches) | 14.0 → **14.0** | 24.8 → **24.8** |
| B. Mixed (patches alternated with upgrades) | 14.0 → 14.0 | 28.6 → 28.9 |
| E. Fill upgrades + Spigot 1, then patches | never | 16.5 → 16.6 |
| D. Patches only | never | 18.7 → 18.7 |
| Best-payback buyer, Tree A/B only, at 60 min | $70.2/min, stuck at S4 F9 (no buy pays) | **$120.0/min, every row maxed by 35.3 min** |

**Standing checks:** rush gap G at 0 / 20 / 50 / 150 Crystals = 1.215 / 1.173 / 1.121 / 1.004, unchanged (route-neutral). κ unchanged; the per-station intake cap rises from 0.488 to 0.833 jars/s (1,757 → 3,000 jars/h), which makes the open J_ref check easier, not harder (§4.3). Target run length unaffected.

**Main finding:** the live Spigot row does not move the 25-minute course ending at all (player A is fill-bound with Spigot 2), but it caps the game afterwards. With 5 levels of −8%, the chain stops at 0.488 jars/s while Swarm and Flight push fill to 0.833, so Swarm 5-10, Flight 10 and Delivery 4 ($637 of upgrades) buy nothing. Ten levels of −7% fix this without changing any time before victory.

## 1. Assumptions

Live config read from `default_config.tres` and `game_config.gd` defaults (none changed by this report): `base_seconds_per_jar` 6.0, `sale_value_per_jar` 3, `taps_per_jar` 4, `centrifuge_capacity_frames` 2 × `frame_jars` 2 (4-jar bucket), `frames_per_hive` 5 (10-jar hive), `overflow_hives` 1 (2 jars), `bottling_seconds_per_jar` 3.0, `truck_capacity_jars` 10, `truck_trip_seconds` 30; rows Swarm $25 × 1.18 (+15%, max 10), Flight $15 × 1.15 (+10%, max 10), Heated Fork $40 × 1.22 (reach only), Gearing $35 × 1.20 (−15% turns, max 5), Spigot Flow $30 × 1.20 (−8%, max 5), Faster Delivery $60 × 1.30 (max 4), Auto-Sell $250 at Delivery 1, patches $40 × 1.25 (six, $449). `gearing_post_auto_cut_includes_bottling = false`, matching the GDD. Costs are floored (`economy.gd:116-123`).

| # | Assumption | Effect |
|---|---|---|
| A1-A11 | As in `first-automation-values.md` §1 and `course-ending-balance.md` B1-B6: fill = (1 + 0.15S)(1 + 0.1F) / 6 jars/s; crank at 4 taps/s; one station; η = 0.8; income = price × η × min(stages) | Same bottleneck model. The sim reproduces the course-ending report exactly (A 14.0 / 24.8, E 16.5, D 18.7) |
| C1 | **A5 (serial centrifuge) is now confirmed** from code: `centrifuge.gd` cycles EMPTY → LOADING → FULL → CRANKING → DONE → BOTTLING → EMPTY, and cells load only in EMPTY/LOADING. Each jar takes exactly `bottling_seconds()` (`centrifuge.gd:430`) | Removes the largest open risk of both earlier reports |
| C2 | Crank turns per bucket = ceil(16 × (1 − 0.15G)): 16, 14, 12, 9, 7, 4 → 4.0, 3.5, 3.0, 2.25, 1.75, 1.0 s | Bucket time = crank + 4 × 3.0 × (1 − cut × P) |
| C3 | **The truck cap is now in the model** (10 jars per 30(1 − 0.15D) s). The course-ending report left it out; it never bound before victory there, but it does at the top of the rows | Post-victory numbers only |
| C4 | Lid lift/drop and close delay (about 1.2 s per bucket) and jar flights are ignored, as before | Errs fast by about 7% on the chain; does not bind before victory |
| C5 | Scripted orders as in the course-ending report. B's exact order there is not written down; mine (patch, Swarm, patch, Spigot, ...) gives 28.6 live vs the report's 28.2 | B only, ±0.4 min |
| C6 | "Best-payback buyer": buys whichever Tree A/B level has the lowest cost / Δincome; stops when no level raises income | A test for dead levels, not a player model |

**Model extension:** none to the `refinery-parameters.md` §2 hour-scale model. The minute-scale model A10 gains the truck stage (C3) and is run to 60 min to test the rows after victory.

## 2. Model

### 2.1 Why the live Spigot row caps the game

| Ceiling (jars/s) | Formula | Live max | Proposed max |
|---|---|---|---|
| Fill | (1 + 0.15S)(1 + 0.1F) / 6 | S10 F10: **0.833** | 0.833 |
| Chain (G5) | 4 / (1.0 + 12 × (1 − cut × P)) | P5 at 0.08: 4 / (1.0 + 7.2) = **0.488** | P10 at 0.07: 4 / (1.0 + 3.6) = **0.870** |
| Truck | 10 / (30 × (1 − 0.15D)) | D4: **0.833** | 0.833 |

Live, the best-payback buyer reaches S4 F9 G5 P5 D3 by 22.6 min, then no buy raises income: Swarm 5-10 ($454), Flight 10 ($52) and Delivery 4 ($131), $637 in all, are dead. With the proposed row it maxes every row (S10 F10 G5 P10 D4) by 35.3 min at $120/min, and fill, truck and chain end within 4% of each other, so no row is wasted.

Variants tested (`spigot_sim.py`):

| Spigot row | Bottling at max | Chain cap (G5) | Row total | Best-payback buyer at 60 min | A victory |
|---|---|---|---|---|---|
| Live: −8% × 5, $30 × 1.20 | 1.80 s | 0.488 | $222 | $70.2/min, stuck | 24.8 |
| Spec item 12: −12% × 5, $30 × 1.20 | 1.20 s | 0.690 | $222 | $99.3/min, S8 (S9-10 dead) | 24.7 |
| −8% × 8, $30 × 1.20 | 1.08 s | 0.752 | $492 | $108.3/min, S9 (S10 dead) | 24.8 |
| **Proposed: −7% × 10, $30 × 1.18** | **0.90 s** | **0.870** | **$701** | **$120.0/min, all maxed at 35.3 min** | **24.8** |

Why −7% rather than more per level: an additive cut saves the same seconds each level, so the relative gain grows with level (P1 +6% chain, P10 +27%), and a 1.18 cost growth roughly cancels it, keeping the payback per level near Swarm's. At 0.07 × 10 the chain lands just above the fill and truck ceilings (0.870 vs 0.833); 0.068 would land on them exactly but is a less readable number.

### 2.2 Why the course ending does not move

Player A buys only Spigot 1-2 before Auto-Sell. At P2 the live and proposed rows differ by 2 points of bottling cut (16% vs 14%) and $1 of cost ($36 vs $35):

- Live S3 F2 G1 P2: fill 0.290, chain 4 / (3.5 + 12 × 0.84) = 0.295 → fill-bound, $41.8/min.
- Proposed S3 F2 G1 P2: chain 4 / (3.5 + 12 × 0.86) = 0.290 → ties fill, $41.7/min.
- Auto-Sell: $250 / $41.7 per min = 6.0 min after Delivery 1 at 8.0 → **14.0 min**. Patches $449 / $41.7 = 10.8 min → **24.8 min**.

E (fill-only) is fill-bound and buys Spigot 1 only: 16.5 → 16.6 min. The "no win before a normal Auto-Sell" floor keeps its 2.6-minute margin.

### 2.3 Income side: base price, fill rate, harvest cycle

The three income numbers are the live placeholders. They are what the 14 / 25-minute pacing was tuned on, so I recommend writing them into the GDD as provisional values, not changing them:

| Quantity | Value | Derivation |
|---|---|---|
| Base sale value | **$3 per jar** | `sale_value_per_jar` |
| Base fill rate | **1 jar per 6 s per hive** (20 bees) | `base_seconds_per_jar`; a 10-jar hive fills in 60 s, its 2-jar overflow in 12 s more, then the hive pauses |
| Harvest cycle | **16 s per 4-jar bucket, 40 s per hive** | crank 16 turns at about 4 taps/s = 4 s, plus 4 jars × 3 s bottling = 12 s; a hive is 2.5 buckets. Uncapping (about 3 s per frame, assumption A3) runs in parallel |
| Reference income I₀ | **$24 per min** | price × η / seconds per jar = 3 × 0.8 × 60 / 6. Every early cost reads as minutes of I₀ (Auto-Sell = 10.4 I₀-minutes) |
| Chain headroom at start | **1.5x** | 0.250 / 0.167 jars/s; closes at about Swarm 3 + Flight 2 (minute 6-7) |

Sensitivity (`income_sens.py`, proposed Spigot row):

| Price | s per jar | A Auto-Sell | A victory | E victory | E − Auto-Sell | Base headroom |
|---|---|---|---|---|---|---|
| **$3** | **6** | **14.0** | **24.8** | **16.6** | **+2.6** | **1.50** |
| $2 | 6 | 21.0 | 37.2 | 24.9 | +3.9 | 1.50 |
| $4 | 6 | 10.5 | 18.6 | 12.5 | +1.9 | 1.50 |
| $3 | 5 | 13.5 | 24.3 | 16.2 | +2.6 | 1.25 |
| $3 | 8 | 18.6 | 32.9 | 20.5 | +2.0 | 2.00 |
| $5 | 10 | 13.9 | 24.7 | 15.4 | +1.5 | 2.50 |
| $3 | 4 | 13.3 | 24.1 | 16.0 | +2.6 | 1.00 (chain binds from minute 0) |

- **Price is a pure time scale:** every time × 3 / price, with no shape change. It is the lever to use if play-tests come out fast or slow.
- **Seconds per jar is not:** it also moves the minute at which the chain binds. Faster fill (4-5 s) makes the chain bind early and Spigot/Gearing become the early buys; slower fill (8-10 s) leaves Spigot useless for longer. $5 at 10 s keeps the same I₀ but shrinks E's margin to 1.5 min.
- **Formula for any other choice:** keep price / seconds per jar = $0.50 per s (I₀ = $24/min at η 0.8) and the start headroom 4 / (16 s × fill) between 1.25 and 2.0, or rescale every early cost by the I₀ ratio.

## 3. Provisional values

| Key | Value | Notes |
|---|---|---|
| `spigot_flow_max_level` | 10 | |
| `spigot_flow_cut_per_level` | 0.07 | Bottling = 3.0 × (1 − 0.07 × level): 3.0, 2.79, 2.58, 2.37, 2.16, 1.95, 1.74, 1.53, 1.32, 1.11, 0.90 s |
| `spigot_flow_base_cost` | 30.0 | Unchanged |
| `spigot_flow_cost_growth` | 1.18 | floor(30 × 1.18^L): 30, 35, 41, 49, 58, 68, 80, 95, 112, 133 |
| `spigot_widen_per_level` | 0.05 suggested | Visual only; Design Votes page decides |
| `sale_value_per_jar` | 3 | Keep; GDD TBD → provisional |
| `base_seconds_per_jar` | 6.0 | Keep; GDD TBD → provisional |
| `bottling_seconds_per_jar` | 3.0 | Keep; GDD TBD → provisional |
| `truck_trip_seconds`, `truck_capacity_jars` | 30, 10 | Keep (GDD "capacity TBD", "trip time TBD"); the truck now meets the fill ceiling at D4 |

All are existing config keys, live in the Dev panel. These are slice values for the one-station 0.3 build; they must be re-derived when 0.4 adds more centrifuges per hive (carry rate) and when Branding, the motor and Deep Frame enter the build.

## 4. Standing checks

### 4.1 Target run length (GDD line 152: about 66 h to the first Royal Crystal at launch)
- Nothing before victory moves (§2.2). After it, one station earns up to $120/min instead of $70, all inside the first 35 minutes and identical on every route. That is below the hour-scale model's resolution.
- Unaffected. The early curve is still not tied to J_ref (open since the 0.2 report).

### 4.2 Rush gap (G = T_R / T_N; T_N = 3 + 69/M, T_R = 2 + 85.5/M, M = 1 + 0.1n)

| Crystals n | M | T_N (h) | T_R (h) | G |
|---|---|---|---|---|
| 0 | 1 | 72.00 | 87.50 | 1.215 |
| 20 | 3 | 26.00 | 30.50 | 1.173 |
| 50 | 6 | 14.50 | 16.25 | 1.121 |
| 150 | 16 | 7.31 | 7.34 | 1.004 |

- Unchanged. Spigot Flow and the income keys are Meadow buys with the same price on both routes, so they take the same δ off both times; with T_R > T_N that can only raise G, never make the rush faster.
- At n = 150, G = 1.004 is inside the "Equal for veterans" band (0.95-1.05).

### 4.3 Throughput cap κ (16 × J_ref)
- Bee jar intake (fill) is unchanged: Spigot acts on bottling, and price/fill are kept.
- Station intake does change: the one-station cap rises from 0.488 jars/s (chain, live) to 0.833 jars/s (truck and fill tie at D4, S10 F10) = **3,000 jars/h**.
- κ is stated in J_ref units and applies equally to both routes, so **κ needs no change**. The open check from the 0.2 report (station cap × stations at hour 27 must exceed J_ref) gets easier: the station cap is now 1.7x higher.

## Risks
- **Tests that pin the old row.** `game_config.gd:100` documents "3.0 -> 1.8 s at level 5"; any of Quinn's tests that assert L5 = 1.8 s or max level 5 will fail on the new values and must be updated with the config change.
- **Spigot L10 visual.** At the live `spigot_widen_per_level` 0.1, the spigot reaches 2.0x radius at L10; the pour-stream radius scales with it. Needs a look before shipping (Decision 3).
- **Skipping automation is still the fastest win** (E 16.6 vs A 24.8). Spigot cannot change that, because A is fill-bound before victory. Unchanged from the course-ending report.
- **η is still unmeasured.** All times scale by 0.8 / η; the ratios and the dead-level finding do not depend on it.
- **Branding at $3 base.** When Branding (+$2.50) enters the build, L1 is +83% on a $3 jar, more than five Swarm levels. That is a GDD value and out of scope here, but if the base price is ever revisited, it should be with Branding in the same pass.
- **Ignored per-bucket overhead (C4)** makes the chain about 7% slower in play; at the top of the rows the chain (0.870 → about 0.81) would then bind just below fill and truck. Acceptable, and it errs slow.

## Decisions needed from the designer
1. **Spigot Flow row:** accept 10 levels of −7% bottling, $30 × 1.18 ($701 in all, 3.0 → 0.9 s)? Alternatives: keep the live −8% × 5 (row caps the game at $70/min after victory), or the spec's −12% × 5 (caps at $99/min, Swarm 9-10 dead). None of the three moves Auto-Sell (14.0) or victory (24.8).
2. **Income side:** write $3 per jar, 1 jar per 6 s per hive and the 16 s bucket / 40 s hive harvest cycle into the GDD as provisional, closing the README TBD? If play-tests come out off-target, change `sale_value_per_jar` first (times scale as 3 / price), not the fill rate.
3. **Spigot width at L10:** `spigot_widen_per_level` 0.05 (1.5x at L10, today's L5 look) or keep 0.1 (2.0x)? A visual number, so it goes on the Design Votes page.
4. **Before final values:** measure η in a play-test (Play → Auto-Sell), and re-derive these values when 0.4 adds carry rate and multiple centrifuges, and when Branding, the motor or Deep Frame enter the build.
