---
author: gerard
type: design
status: proposed
description: Spigot Flow fills more jars at once - each Y-branch nozzle fills its own jar (1/1/1/2/3 nozzles at levels 1-5), with the single-nozzle levels keeping a time cut; effects on bottling, jar supply, truck, Auto-Sell, selling, honey flow, UI and the one-stream rule
---
# Spigot Flow: fill more jars at once
**Sources:** `GDD.md` (§2 Stage 2 last line and Stage 3 Bottling & Selling; §2 Building the farm: ground jars, several hives; §2 Bee carry; §3 Tree B: Spigot Flow, Tool Upgrades After Automation, Income side, Auto-Sell, Automation; §4 Centrifuge Tiers and Jar Crate Tiers; §5 Leaderboards; §6 Offline Earnings; Glossary), `game/specs/0.3.6-after-final-polish.md` (items 6-7, paused 12/8), `game/scenes/props/spigot_levels.tscn` (node names only: nozzle count per level), `game/PATTERNS.md` (Type Object; Update Method and Game Loop).
**Trigger:** Designer, 12/8: "the goal with the spigot upgrade is to fill more jars at once." Today the GDD gives Spigot Flow −14% bottling time per level (max 5) and Stage 3 fills "one at a time".

**Settled, not reopened:** the Y-branch look (spigot r1-b), levels 1-5 = `props/spigot_levels.tscn`, groups `SpigotLevel1..5` on the centrifuge, scale 1 at every level, `spigot_widen_per_level` retired; max level 5; Spigot Flow applies to every centrifuge; Gearing does not speed up bottling.

---

## 1. Concept

Spigot Flow becomes the upgrade that widens the pour: at each level the spigot shows that level's Y-branch group, and **every nozzle fills its own jar at the same time**. A "pour" is one batch: up to N empty jars fly from the crate together, one under each nozzle, fill together while the bucket's honey level drops N times as fast, get their lids, and load onto the truck (or the crate, or the ground) as today.

**What the picked look fixes.** `spigot_levels.tscn` has `Nozzle1` only in Level1-3, `Nozzle1-2` in Level4 and `Nozzle1-3` in Level5. So, with one jar per nozzle, the art already sets the jar count per level to 1, 1, 1, 2, 3 (level 0 keeps today's single `Spigot`, 1 jar). Levels 1-3 cannot show more jars without a new model, so they need some other gain. That is the open design question, and the options below are the ways to answer it.

**Buildability (Type Object).** Jars per level and time cut per level are arrays in `game_config.gd`, read when used and shown in the Dev panel. A later spigot level, or a centrifuge tier with its own spigot, is a data edit, not new code. The new code is: N jar spots taken from the nozzle tips, a batch in the bottling state, and N streams (if decision 2 picks that). No new screens, no new models beyond the picked groups.

### Options

| | A. Split: speed first, then width (recommended) | B. Stack: speed every level, width at 4-5 | C. Shared flow: width is only the look |
|---|---|---|---|
| Levels 1-3 | time cut per level, one jar | time cut per level, one jar | time cut per level, one jar |
| Levels 4-5 | 2 then 3 jars at once; per-jar time holds at the level-3 value (or Terry's own value) | 2 then 3 jars at once, and the time cut keeps going | 2 then 3 jars fill together, but the bucket's outflow is shared, so throughput still comes only from the time cut |
| Meets "more jars at once" | yes, as the payoff of the last two levels | yes | only to the eye |
| Balance | Terry re-fits: the level-5 ceiling becomes 3 jars per batch time instead of one fast jar | biggest jump at 4-5; easiest to overshoot the fill and truck ceilings | no re-balance: today's numbers stand |
| Code | batch + N spots | same as A | same as A, simplest maths |
| Shop text reads | "Faster pour" (1-3), "Fills 2 jars at once" / "Fills 3 jars at once" (4-5) | both lines at 4-5 | "Fills 2 jars at once" but no faster than level 3 would suggest: risks feeling fake |

**Recommendation: A.** It matches what the player sees: levels 1-3 look like a better pipe on one nozzle and pour faster; levels 4-5 sprout branches and fill more jars, which is the designer's stated goal and the moment that feels new. Holding per-jar time at 4-5 keeps the ceiling in one place for Terry (jars per batch ÷ batch time) and stops 4-5 from stacking two multipliers. B is the fallback if Terry finds A's level 4 too small a step for its price. C is cheapest to balance but makes the headline upgrade a cosmetic one.

## 2. Rules

- **Gating and earning:** unchanged. Bought in the Shop with in-game money, one level at a time, needs a centrifuge (from 0.4), max level 5. Costs re-fitted by Terry (A changes what levels 4-5 are worth).
- **Batch size:** a pour takes `n = min(SPIGOT_JARS_PER_LEVEL[level], whole jars of honey left in the bucket, empty jars available, room to put full jars)`. A short batch fills fewer jars and leaves the spare nozzles dry (decision 3).
- **Batch time:** every jar in a batch fills over the same batch time, `BOTTLING_SECONDS_PER_JAR × time factor of the level`. A short batch takes the same time as a full one (simple; one stream length).
- **Bucket:** drains by n jars of honey per batch, so the honey level drops n times as fast. Any leftover below one jar follows today's rule (unchanged by this proposal).
- **Lost or reset:** nothing breaks or decays (§4). Like every research and upgrade, the level resets with the farm on a Reset. Spigot Flow is not on the Crystal starting-upgrade whitelist; adding it would be a separate decision.
- **Several centrifuges (from 0.4):** the level applies to every centrifuge, each pouring its own batches. A centrifuge tier replaced on the same spot keeps the level.

## 3. Interactions

| System | How N jars at once meets it |
|---|---|
| **Bottling loop (§2 Stage 3)** | "One at a time, a jar flies under the spigot" becomes "up to N jars fly under the nozzles". Extraction still ends with bottling starting by itself, in both phases (bottling was never manual). The jar spots must sit under the nozzle tips: the C6 attempt showed the pipes pour about 8 cm further out than today's `SpigotJar`, so the spots come from each level group's nozzle positions, not the old spot (a note for Bob and Patricia; the spec's "the `SpigotJar` spot doesn't move" line no longer holds at levels 4-5). |
| **Jar supply (crate, ground jars)** | Empty jars are taken N at a time from the crate; the crate's shown empty jars must cover the largest batch. Full jars: from 0.4, ground jars have a small cap with no crate; a batch only fills as many jars as there is room for, and bottling pauses at the cap as today. Crate tiers (§4) hold more waiting jars and a bigger truck load; Terry checks each tier's size against the largest batch so a batch never strands jars. |
| **Truck** | A batch can fill the truck part-way through: jars that fit load, the rest go to the crate (today's rule for jars bottled while the truck is away). Truck capacity need not be a multiple of N. |
| **Auto-Sell** | Leaves when the truck is full, as today. With batches the truck reaches "full" in steps of N, so a departure can come mid-batch; the leftover jars wait in the crate and load on return. No new rule. |
| **Selling** | Price per jar, the Sell ($X) icon and the summary (jars, price per jar, total) are unchanged: a load is still truck capacity in jars. Income rises only where bottling was the slowest step. |
| **Honey flow and ceilings (§3 Tree B)** | The GDD sizes Spigot Flow to "lift the bottling ceiling to meet the fill and truck ceilings". Under A, the level-5 bottling rate is 3 jars per batch time. If it ends above the fill or truck ceiling the extra is wasted; below it, bottling stays the bottleneck. Terry re-fits so level 5 meets the ceilings again, or decides it may exceed them (decision 4). Bee carry (from 0.4) feeds the bucket only when its lid is off, so a faster-emptying bucket opens sooner and takes the hive pile sooner. Gearing's post-automation cut still leaves bottling alone. |
| **Refinery divert (capstone, later)** | Divert takes a share of each jar; jars per hour may rise, but the Refinery's throughput cap (`CAP_THROUGHPUT_MAX`) is in jars per hour, so it still bounds charging. |
| **Rush gap and opt-in leaderboards** | Spigot Flow is a Sunny Meadow upgrade owned by both the rush and the normal route, so the route ratio barely moves. But if the level-5 bottling ceiling moves (decision 4), early-run production moves, and with it run time: Terry re-checks the rush gap at his Crystal tiers and the "equal for veterans" band. Opt-in leaderboards: no stored runs exist before launch, so no content-version split is needed; if this changes after launch, run times before and after must not be compared (the content-version field already covers this). |
| **Offline earnings (Update Method)** | Bottling while away catches up in **one computed step**: jars bottled = min(honey available, empty jars and room, elapsed ÷ batch time × jars per batch), counted in whole batches, never by replaying frames. Batches only change the rate term. |
| **UI (§9, `UI_DESIGN.md`)** | No new screen. The Shop row's name stays; its description and note change per level (decision of wording at apply time, EN and FR, French house style). Item 7's per-level icons (`spigot_flow_1..5`) already show the nozzles, so they now tell the truth about jar count. The Dev panel gets the new arrays. |
| **One-stream rule** | Today (play-test 12/6, `tests/test_pour.gd`): one stream, over the visible jar, from the spigot's height, with the centrifuge's own stream hidden. With N jars it becomes "one stream per filling jar, from its nozzle tip, over that jar" (recommended), or stays one stream (decision 2). Streams are thin meshes, not particles, so three are well inside the 60 FPS web budget; Reduce motion keeps them (they show progress, not juice). |
| **Juice** | Jar landing squash and lid pop play for each jar in a batch; a small stagger between jars (`JAR_FLY_STAGGER_SECONDS`) keeps three landings readable and uses the existing flying-jar pool. |

## 4. Impact table

| System | Effect | Risk |
|---|---|---|
| Bottling (§2 Stage 3) | batches of 1-3 jars; GDD wording changes from "one at a time" | low: same state, a count instead of one |
| Jar spots and look | spots follow nozzle tips at each level | medium: the C6 pipe-length mismatch must be fixed first or the streams miss the jars |
| Jar supply / ground jars / crate tiers | N empties drawn, N fulls stored | low: needs a check that every cap fits the largest batch |
| Truck and Auto-Sell | fills in steps; mid-batch departures | low: existing overflow-to-crate rule covers it |
| Selling | unchanged per jar | none |
| Bottling ceiling vs fill and truck | level 5 rate re-fitted | medium: overshoot wastes the upgrade; undershoot keeps bottling the bottleneck |
| Bee carry and centrifuge tiers (0.4) | bucket empties faster, opens sooner | low, but bigger tiers make the spigot matter more: re-check when tiers get numbers |
| Rush gap / leaderboards | small; only if the ceiling moves | low: Terry re-check |
| Offline catch-up | closed form, rate term only | low |
| UI and text | row text per level, EN/FR | low |
| One-stream rule | becomes per jar (if picked) | low: tests for one stream need updating, not deleting |

## 5. Parameters for Terry

1. `SPIGOT_JARS_PER_LEVEL[0..5]`: jars filled at once per level. Under A and B the picked art fixes it to the nozzle count (1, 1, 1, 1, 2, 3 for levels 0-5); Terry confirms, he does not tune it. Under C it is visual only.
2. `BOTTLING_SECONDS_PER_JAR`: base batch time at level 0 (existing `bottling_seconds_per_jar`).
3. `SPIGOT_FLOW_CUT_PER_LEVEL`: time cut per level (existing `spigot_flow_cut_per_level`); with option A, which levels apply it.
4. `SPIGOT_TIME_FACTOR[0..5]` (optional, replaces 3 if used): the batch-time factor for each level, so levels 4-5 can hold, keep cutting, or slow a little for wider pours.
5. `SPIGOT_FLOW_BASE_COST`, `SPIGOT_FLOW_COST_GROWTH`, and optionally `SPIGOT_FLOW_COST_OVERRIDE[level]`: re-price for the jump in value at levels 4-5.
6. `JAR_FLY_STAGGER_SECONDS`: gap between jars flying into a batch (feel only; no throughput effect if it overlaps the batch time).
7. Checks, not new variables: the level-5 bottling rate against the fill and truck ceilings (§3 Income side); `CRATE_EMPTY_JARS_SHOWN`, the ground-jar cap and each crate tier's capacity against the largest batch; the rush gap if the ceiling moves.

`SPIGOT_FLOW_MAX_LEVEL` stays 5 (set by the five picked groups).

## Decisions needed from the designer
1. **Which option:** A (speed at 1-3, 2 and 3 jars at 4-5, per-jar time held), B (speed every level plus jars at 4-5), or C (jars only to the eye, today's numbers)? Recommended: A.
2. **Streams:** one stream per filling jar, each from its nozzle (recommended), or keep one stream at levels 4-5 as today?
3. **Short batches:** when honey, empty jars or room are short of N, pour the jars that fit now (recommended), or wait until a full batch is possible?
4. **Ceiling:** should level 5 just meet the existing fill and truck ceilings (today's GDD aim), or may it exceed them to leave headroom for more hives and centrifuge tiers in 0.4?

Until decided, items 6-7 of `game/specs/0.3.6-after-final-polish.md` stay paused; after the decision Terry fits the numbers, the GDD is edited (§2 Stage 3, §3 Tree B Spigot Flow), and items 6-7 return with the jar spots moved to the nozzle tips.
