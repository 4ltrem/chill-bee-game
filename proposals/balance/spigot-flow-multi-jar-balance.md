---
author: terry
type: balance
status: proposed
decided: 2026-12-08
decision: curve [1, 2, 4, 6] at max level 3, $30 x 1.30 ($30, 39, 50); the tier 1 crate holds 10 jars (its two cells hold about as much floor as the old crate half that showed 10), so the pause rule never binds before the truck is full and pacing stays 14.0 / 24.8 min with no truck change; tier 2/3 counts are left to the Jar Crate Tiers proposal; the Shop shows Spigot levels as-is (no hiding or crate note). Next: GDD apply, and spec 0.3.7 items 3-4 change from 2 places to 10 jar places in the tier 1 crate
description: Numbers for the decided multi-jar Spigot Flow (option A) - jars at once 1, 2, 4, 6 (one Spigot level per crate tier, max level 3; or 1-6 at max 5), $30 x 1.30, pour 3.0 s per round; the decided pause rule with the 2-slot tier 1 crate pushes victory from 24.8 to about 32 min and the post-victory cap from $120 to $53/min, so a truck trip of 15 s (or crate tiers sooner) is needed to hold the 25-minute target
---
# Spigot Flow, more jars at once: levels, costs and re-checks (0.3.x, provisional)
**Sources:** `GDD.md` (§2 Stage 3 line 92; §3 Tree B lines 103-110; §4 Centrifuge Tiers line 164, Jar Crate Tiers line 166; Progression Trees "Target run length" line 153; Glossary rows Equal for veterans line 320, Throughput cap line 339), `proposals/design/spigot-flow-multi-jar.md` (frontmatter decision of 2026-12-08; §2 Rules; §3 Interactions; Parameters for Terry 1-11), `proposals/balance/spigot-income-balance.md` (ceilings, harvest cycle, model C1-C6), `proposals/balance/upgrade-max-levels.md` (tool-row rule, option 1 numbers), `proposals/balance/course-ending-balance.md` (player orders A, B, D, E; patches $449), `proposals/balance/refinery-parameters.md` §2 (run model, rush gap only), `game/specs/0.3.7-playtest-fixes.md` (items 3-4: crate slots, tier 1 half crate), `game/scenes/props/jar_crate.tscn`, `jar_crate_t2.tscn`, `jar_crate_t3.tscn` (`Slots/SlotN` markers: 2, 4, 6), `game/scripts/game_config.gd` and `default_config.tres` (live values), `game/scripts/centrifuge.gd:310-320, 388-448` (bottling cycle). Model script (throwaway): `game/reports/_runs/terry-spigot-multi-jar/multijar_model.py`.
**Trigger:** Orchestrator for the designer, 2026-12-08: model the numbers for the decided Spigot Flow multi-jar proposal (option A; no empty jar = bottling pauses with honey in the bucket; Terry fits jars per level to the bucket batch sizes so no level is wasted; the crate is a soft cap lifted later by Jar Crate Tiers).

---

## Summary

| # | Parameter (config key) | Live (0.3.6) | Proposed | Why |
|---|---|---|---|---|
| 1 | `spigot_jars_at_once` | (one jar) | **[1, 2, 4, 6]** (alt. [1, 2, 3, 4, 5, 6]) | Spigot level L fills as many jars as a tier L crate has slots (2, 4, 6). Fewest dead levels at every batch size (§2.2) |
| 2 | `spigot_flow_max_level` | 5 | **3** (alt. 5) | The crate tops out at 6 slots, so 6 outlets is the ceiling; the tool-row rule allows fewer levels "when the ceiling is reached sooner" |
| 3 | `spigot_flow_base_cost`, `spigot_flow_cost_growth` | $30, 1.30 | **$30, 1.30** ($30, 39, 50 = $119; alt. five levels $269) | Only level 1 opens anything with the tier 1 crate; $30 keeps it at minute 4 as today. Levels 2-3 re-priced with the crate tiers |
| 4 | `bottling_seconds_per_jar` (now per round) | 3.0 | **3.0** (settled: today's pour time) | One round = 3.0 s, the jar's fly-in inside it, as the code does per jar today |
| 5 | `jar_fly_seconds` | 0.5 | **0.5** | Inside the round; adds 0.5 s only when the next round needs empties that are still out (§2.1) |
| 6 | `spigot_jar_stagger_seconds` (new) | - | **0.1** (visual only) | 6 jars land over 0.5 s and still show 2.0 s of pour; out of the chain time |
| 7 | `centrifuge_capacity_frames` × `frame_jars` | 2 × 2 = 4 | unchanged | Batch 4 now; 6 / 8 / 10 with Deep Frame 1-3 (assumed +1 jar per frame per level) |
| 8 | crate slots per tier | 2 (t1 on the farm) | 2 / 4 / 6 (from the scenes) | Soft cap: jars per round ≤ slots holding an empty jar |
| 9 | `truck_trip_seconds`, `truck_capacity_jars` | 30, 10 | **trip 15 s** (Decision 3), 10 jars | With the pause rule, a 30 s trip makes the truck the bottleneck from minute 0 |
| 10 | `gearing_post_auto_cut_includes_bottling` | false | **false** | Spigot is the bottling lever; no double effect |
| - | retired | `spigot_flow_cut_per_level` 0.14, `spigot_widen_per_level` 0.1 | removed | Decided |

| Re-check (η = 0.8, player A = normal) | Live 0.3.6 | Multi-jar, t1 crate, trip 30 s (as decided) | + trip 15 s (proposed) | + t3 crate later (trip 15 s) |
|---|---|---|---|---|
| Auto-Sell (min) | 14.0 | 18.8 (17.4 if A skips the dead 2nd Spigot level) | **14.3** (13.3) | 14.0 (13.1) |
| Course victory (min, target ~25) | 24.8 | **32.9** (31.6) | **25.0** (24.1) | 24.8 (23.9) |
| E (fill buys + Spigot 1) / D (patches only) victory | 16.0 / 18.7 | 22.4 / 19.3 | 16.4 / 18.7 | 15.5 / 18.7 |
| Post-victory income cap, Delivery 4 / 5 | $120 / $120 | **$53.3 / $64.0** | $68.6 / $76.8 | $120 / $120 |
| Binding ceiling at max | fill = truck | truck/crate system 0.370 jars/s | system 0.476 | fill 0.833 |

**Standing checks:** rush gap G at 0 / 20 / 50 / 150 Crystals = 1.215 / 1.173 / 1.121 / 1.004, unchanged (route-neutral Meadow buys; G = 1.004 is inside "Equal for veterans"). Bee jar intake is unchanged, so κ needs no change; but the one-station intake cap falls from 3,000 to 1,333 jars/h with the tier 1 crate (1,714 with a 15 s trip), which makes the open J_ref check 2.25x harder until crate tiers exist (§4.3). Target run length unaffected.

**Main finding:** the Spigot curve is not what moves the pacing. With an unbounded crate (today's `+N` overflow) the multi-jar row keeps Auto-Sell 14.0 and victory 24.8 exactly. The decided **pause rule with the 2-slot tier 1 crate** is what costs 8 minutes: while the truck is away only 2 jars can be bottled, so each truck cycle is the trip plus 8 jars bottled at home. Even the old −14% row would end at 35.8 min under that rule. The crate soft cap also means **every Spigot level above 1 buys nothing** until Jar Crate Tiers exist.

## 1. Assumptions

Live values (`default_config.tres`): `bottling_seconds_per_jar` 3.0, `jar_fly_seconds` 0.5, `centrifuge_capacity_frames` 2, `frame_jars` 2, `truck_capacity_jars` 10, `truck_trip_seconds` 30, `faster_delivery_trip_cut_per_level` 0.15 with max level 5 in the build (GDD says 4; both reported), Gearing −15% turns ×5, Swarm, Flight, Auto-Sell and patch rows as in `upgrade-max-levels.md` §1.

| # | Assumption | Effect |
|---|---|---|
| A1 | Bottleneck model of `spigot-income-balance.md` (A1-A11, C1-C3) and `upgrade-max-levels.md` reused unchanged: fill = (1 + 0.15S)(1 + 0.1F)/6 jars/s, crank ceil(16(1 − 0.15G)) turns at 4 taps/s, η = 0.8, income = $3 × η × min(stages) | The script reproduces the live 14.0 / 24.8 / $120 exactly (row R0) |
| A2 | A round lasts `bottling_seconds_per_jar` with the fly-in inside it: today `centrifuge.gd:438` counts one cycle per jar of exactly `bottling_seconds()`, flight included | Rounds × 3.0 s, not rounds × 3.5 s |
| A3 | **Slot wait.** A slot gets an empty jar back only when its full jar lands on the truck (0.3.7 item 3). Round i+1 waits `jar_fly_seconds` more when its jars plus round i's exceed the slots | +0.5 s per round when K = S (e.g. 2 outlets, 2 slots) |
| A4 | **Pause rule as a buffer of S jars** (decided): while the truck is away at most S jars are bottled (all slots full), then bottling pauses. On its return the truck takes the S waiting jars and waits at home for the other C − S | New stage below (§2.1). The hive keeps filling to its 12-jar cap meanwhile, so the chain is never starved; steady state only |
| A5 | Before Auto-Sell the player taps Sell as soon as the truck is full (inside η) | As in earlier reports |
| A6 | Batch = full bucket, `centrifuge_capacity_frames` × `frame_jars` = 4 jars; Deep Frame levels 1-3 give 3, 4, 5 jars per frame (GDD gives only 2 → 5 over 3 levels), so batches 6, 8, 10 | Deep Frame is not in the 0.3 build; used for the curve fit only |
| A7 | Crate slots per tier = the scenes' `Slots` markers: t1 2, t2 4, t3 6. The farm has t1 (0.3.7 item 4) until the Jar Crate Tiers row exists | The soft cap |
| A8 | Part-filled rounds (§2 rule 5 of the design) are inside A4's bound: jars that do not fit go back to slots and count against S | Formula stays an upper bound |
| A9 | Player orders as in the course-ending report. "A one-Spigot" drops A's second Spigot buy, which opens nothing with a t1 crate | Shows the cost of the dead level ($39) |

**Model extension:** none to the `refinery-parameters.md` §2 hour-scale model. The minute-scale model gains two terms: the chain counts whole pour rounds with the slot wait, and the truck stage becomes a **truck/crate system** stage:

- chain c = B / (crank + rounds × 3.0 + waits × 0.5), rounds = ceil(B / k), k = min(K[level], S, B)
- system = C / (T + max(C − min(S, c × T), 0) / c), T = trip × (1 − 0.15 D)

The old truck ceiling C / T is the S → ∞ limit of the second line.

## 2. Model

### 2.1 Why the pause rule binds

At base (no upgrades), t1 crate (S = 2), today's truck (C = 10, T = 30 s):
- chain c = 4 / (4.0 + 4 × 3.0) = 0.250 jars/s (unchanged from today at level 0)
- system = 10 / (30 + (10 − 2) / 0.250) = 10 / 62 = **0.161 jars/s**, below the base fill of 0.167. Without the pause it was min(0.250, 10/30) = 0.250.

At player A's Auto-Sell build (S3 F2 G1 P1 D1): fill 0.290; chain 4 / (3.5 + 2 × 3.5) = 0.381; system 10 / (25.5 + 8 / 0.381) = 10 / 46.5 = 0.215. The system binds 26% under fill, so Swarm and Flight levels bought then add nothing: A's income at that point is $31/min instead of $41.7/min, and every later time stretches by about that ratio (24.8 → 32.9 min).

Levers for the 25-minute target (one at a time, `multijar_model.py` rows L1-L5):

| Lever | A Auto-Sell / victory | E / D victory | Cap D4 | Note |
|---|---|---|---|---|
| none (as decided) | 18.8 / 32.9 | 22.4 / 19.3 | $53.3 | D (patches only) now ties a normal Auto-Sell |
| trip 20 s | 15.4 / 27.0 | 18.3 / 18.7 | $62.6 | |
| **trip 15 s** | **14.3 / 25.0** | **16.4 / 18.7** | **$68.6** | E − Auto-Sell margin 2.1 min (was 2.0) |
| price $4 | 14.1 / 24.7 | 16.8 / **14.5** | $71.1 | Breaks the floor: patches-only wins at minute 14.5 |
| start crate t2 (4 slots) | 16.5 / 28.9 | 19.7 / 18.7 | $80.0 | Needs t2 on the farm before its upgrade exists |
| t3 crate (6 slots) | 14.7 / 25.6 | 17.6 / 18.7 | $90.0 | The later crate upgrade alone nearly restores it |
| trip 15 s + t3 crate | 14.0 / 24.8 | 15.5 / 18.7 | $120.0 | Today's numbers back |

Formula for any truck: the system meets the fill f when T + (C − S)/c ≤ C/f. At A's Auto-Sell build (f = 0.290, c = 0.381, C = 10, S = 2): T ≤ 34.5 − 21.0 = 13.5 s at D1, so a base trip ≤ 13.5 / 0.85 = 15.9 s. Hence **15 s**.

### 2.2 Fitting the curve to the batch sizes

Bottling seconds per batch (rounds × 3.0 + slot waits), and the levels that do nothing ("dead": no faster than the level below):

| Batch B (jars) | Crate S | Curve 1, 2, 3, 4, 5, 6: seconds | dead | Curve 1, 2, 4, 6: seconds | dead |
|---|---|---|---|---|---|
| 4 (base) | 2 (t1) | 12, 6.5, 6.5, 6.5, 6.5, 6.5 | 2, 3, 4, 5 | 12, 6.5, 6.5, 6.5 | 2, 3 |
| 4 | 4 (t2) | 12, 6, 6, 3, 3, 3 | 2, 4, 5 | 12, 6, 3, 3 | 3 |
| 4 | 6 (t3) | 12, 6, 6, 3, 3, 3 | 2, 4, 5 | 12, 6, 3, 3 | 3 |
| 6 (Deep Frame 1) | 6 | 18, 9, 6, 6, 6, 3 | 3, 4 | 18, 9, 6, 3 | none |
| 8 (Deep Frame 2) | 6 | 24, 12, 9, 6.5, 6.5, 6.5 | 4, 5 | 24, 12, 6.5, 6.5 | 3 |
| 10 (Deep Frame 3) | 6 | 30, 15, 12, 9.5, 6.5, 6.5 | 5 | 30, 15, 9.5, 6.5 | none |

- **Why 6 is the top:** the biggest crate has 6 slots, and the design opens no more outlets than slots holding an empty jar. Any entry above 6 is dead forever under the three GDD crate tiers.
- **Max level 5 forces [1, 2, 3, 4, 5, 6]:** entries start at 1, rise every level and stop at 6, so there is no choice left. At the base batch of 4, three of its five levels are dead even with a t3 crate, because 4 jars only split into 4, 2 or 1 rounds.
- **[1, 2, 4, 6] at max level 3** follows the two things that cap a round: it halves the rounds of every even batch per level, and **level L matches crate tier L** (2, 4, 6 slots), so a player who owns tier L has no dead Spigot level up to L at batches 6 and 10, and only the top level is dead at batches 4 and 8. It is my recommendation. It also needs 3 re-composed spigot groups and icons instead of 5.
- **No curve avoids dead levels at batch 4 with the t1 crate:** the crate holds 2 slots, so only level 1 can ever open. This is the soft cap the designer accepted; it is flagged in Risks.
- **Centrifuge Tiers (capacities TBD):** for the 1-6 curve, every level counts only at batches of 17, 18, 21-24 or 26+ jars (e.g. a 6-frame radial extractor with Deep Frame 2+: 24 or 30). For the 1, 2, 4, 6 curve any even batch of 6, 10, 12+ works. The Centrifuge Tiers proposal should pick capacities from these sets.

### 2.3 Prices

- Before victory only level 1 opens anything (t1 crate). Level 1 at $30 halves the rounds of a base bucket (12.0 → 6.5 s); with a 15 s trip it lifts the base system from 0.213 to 0.278 jars/s, +$9.4/min, a 3.2-minute payback, near Swarm's early levels. Keep **$30**.
- The level price barely moves the course: $20 or $45 base shifts victory by −0.8 / +1.3 min (rows P1, P2). So the row is priced for after the course.
- Levels 2-3 open only with crate tiers 2-3, whose costs are TBD. Placeholder: **$30 × 1.30 → $39, $50** ($119 in all; for the five-level alternative $30, 39, 50, 65, 85 = $269, today's row). Rule for the re-price: cost of level L ≈ p × ΔI_L, where ΔI_L is the income gain of level L measured with crate tier L owned and p the level-1 payback (about 3 minutes), so a level never costs more than the crate it needs makes useful.

### 2.4 Ceilings at max

S10 F10 G5, Spigot at max, η = 0.8 (jars/s):

| Case | Fill | Chain | Truck C/T | Truck/crate system | Cap $/min (D4 / D5) |
|---|---|---|---|---|---|
| Live 0.3.6 (−14% × 5, `+N` crate) | 0.833 | 0.870 | 0.833 | (unbounded) | 120 / 120 |
| t1 crate, trip 30 s | 0.833 | 0.533 (2 jars per round) | 0.833 | **0.370** / 0.444 | **53.3 / 64.0** |
| t1 crate, trip 15 s | 0.833 | 0.533 | 1.667 | 0.476 / 0.533 | 68.6 / 76.8 |
| t3 crate, trip 30 s | 0.833 | 1.000 (one round) | 0.833 | 0.625 / 0.870 | 90.0 / 120 |
| t3 crate, trip 15 s | 0.833 | 1.000 | 1.667 | 1.000 / 1.000 | 120 / 120 |

With the t1 crate the chain itself (0.533) is capped by 2 jars per round, far under fill; Swarm 6-10 and Flight's top levels stay dead until crate tiers. With t3 and a 15 s trip the system overshoots fill by 20% at D4: Faster Delivery 4-5 then add nothing at max, so the trip and the crate's truck load (GDD: each tier "makes a bigger truck load") must be set together in the crate proposal.

## 3. Provisional values

| Key | Value | Notes |
|---|---|---|
| `spigot_jars_at_once` | [1, 2, 4, 6] | Alt. [1, 2, 3, 4, 5, 6]; level 0 = today's spigot on the centrifuge |
| `spigot_flow_max_level` | 3 | Alt. 5. The array length must be max + 1 (a test checks it, and the outlet markers) |
| `spigot_flow_base_cost` | 30.0 | Unchanged |
| `spigot_flow_cost_growth` | 1.30 | Unchanged; levels 2+ re-priced with Jar Crate Tiers |
| `bottling_seconds_per_jar` | 3.0 | Means "one pour round" now; settled |
| `jar_fly_seconds` | 0.5 | Unchanged |
| `spigot_jar_stagger_seconds` | 0.1 | Visual only; keep (K_max − 1) × stagger ≤ round − fly − 1.5 s visible pour, i.e. ≤ 0.2 s at 6 jars |
| `gearing_post_auto_cut_includes_bottling` | false | Unchanged |
| `truck_trip_seconds` | 15 (Decision 3) | GDD "30 s down to 12 s" becomes 15 → 6 s at D4 (7.5 s at D5) |
| `truck_capacity_jars` | 10 | Unchanged; set per crate tier in the crate proposal |
| retired | `spigot_flow_cut_per_level`, `spigot_widen_per_level` | Decided |

GDD Income-side line: the 40 s per hive harvest at level 0 is unchanged (4 s crank + 4 × 3.0 s per 4-jar bucket, 2.5 buckets); level 1 makes it 26 s (4 + 6.5 s per bucket).

## 4. Standing checks

### 4.1 Target run length (about 66 h to the first Royal Crystal at launch)
Unaffected: every change is minutes inside Phase 1 and the first station, below the hour model's resolution. The early curve is still not tied to J_ref.

### 4.2 Rush gap (G = T_R / T_N; T_N = 3 + 69/M, T_R = 2 + 85.5/M, M = 1 + 0.1n)

| Crystals n | M | T_N (h) | T_R (h) | G |
|---|---|---|---|---|
| 0 | 1 | 72.00 | 87.50 | 1.215 |
| 20 | 3 | 26.00 | 30.50 | 1.173 |
| 50 | 6 | 14.50 | 16.25 | 1.121 |
| 150 | 16 | 7.31 | 7.34 | 1.004 |

Unchanged: Spigot Flow, crate slots and the truck are the same Meadow buys on both routes. One direction to watch: if the soft cap pushes players to the 3-cell crate, the space-limited rush gives up more tiles than the normal route, which lowers J_R and raises G (safe for new players). At n = 150 both routes are κ-capped, so G = 1.004 holds. Quantify in the crate proposal.

### 4.3 Throughput cap κ
- Bee jar intake (fill) is unchanged, so **κ (in J_ref units) needs no change.**
- Station intake does change: the one-station cap falls from 0.833 jars/s (3,000 jars/h) to 0.370 (1,333 jars/h) with the t1 crate and a 30 s trip, or 0.476 (1,714) with a 15 s trip. The open check from the 0.2 report (station cap × stations at hour 27 must exceed J_ref) is therefore 2.25x (1.75x) harder until crate tiers lift it; with a t3 crate it is back to 3,000 jars/h.

## 5. Missing inputs (not invented)
- Centrifuge Tier capacities, costs and unlocks (GDD §4 TBD): only the sets of batch sizes that suit each curve are given (§2.2).
- Jar Crate Tier costs, unlocks and truck load per tier (GDD §4 TBD): needed to price Spigot levels 2-3 and to set the truck so it meets fill at max.
- Deep Frame's per-level jars (assumed 3, 4, 5 per frame).
- The ground-jar cap (from 0.4): it limits a round like crate slots; a cap of 1-2 would make every Spigot level dead on a crate-less centrifuge.
- η (still unmeasured; every minute scales as 0.8 / η).

## Risks
- **Dead Spigot levels (flag).** With the t1 crate on the farm, Spigot levels 2+ (either curve) open no extra jar until Jar Crate Tiers ship. Player A's usual second Spigot buy wastes $39. A Shop line that only offers the next level when the crate has enough slots (or says "needs a bigger crate") avoids a bought level that does nothing.
- **Course pacing breaks as decided.** Without a lever, victory moves to about 32-33 min and patches-only (19.3) beats a normal Auto-Sell (18.8): the "no win before a normal Auto-Sell" floor is lost. A 15 s trip restores both.
- **Post-victory cap.** $120 → $53/min until crate tiers; Swarm 6-10 and Flight's top levels are dead after victory in that window.
- **Slot wait (A3).** If the code refills a slot with an empty the moment its full jar leaves (not when it lands), the 0.5 s wait goes and the t1 chain rises 0.533 → 0.571; the conclusions do not change.
- **The pause cuts the old `+N` placeholder** from 0.3.7 item 3; tests that expect `+N` growth must change with this rule.
- **Overshoot later.** A 15 s trip with a t3 crate overshoots fill by 20% at D4, leaving Faster Delivery 4-5 dead at the very top; settle trip and truck load per crate tier together.
- Model is steady state; the first truck cycle and partial buckets are ignored (errs slightly fast early, slow is the safe side).

## Decisions needed from the designer
1. **Curve and max level:** [1, 2, 4, 6] at max level 3 (level L = crate tier L, fewest dead levels, 3 re-composed groups and icons), or [1, 2, 3, 4, 5, 6] at max level 5 (forced by the 6-slot top crate; 3 of 5 levels dead at the base batch even with a full crate)?
2. **Price:** keep $30 × 1.30 as placeholders ($119 for three levels, $269 for five), re-priced with the Jar Crate Tiers proposal by the rule in §2.3?
3. **Holding the 25-minute victory under the pause rule:** shorten `truck_trip_seconds` 30 → 15 s (victory 25.0, Auto-Sell 14.3; Faster Delivery's GDD line becomes 15 → 6 s), accept about 32-33 min until crate tiers, or bring the Jar Crate Tiers row into the course window (t3 alone: 25.6)?
4. **Dead levels in the Shop:** offer the next Spigot level only when the crate has slots for its jars, or sell it and let it wait for the crate?
5. **Stagger:** confirm `spigot_jar_stagger_seconds` (0.1 s) is visual only, outside the round's 3.0 s.
6. **Before final values:** measure η in a play-test; re-derive levels 2+ and the truck with the Jar Crate Tiers and Centrifuge Tiers proposals (both need batch sizes from §2.2).
