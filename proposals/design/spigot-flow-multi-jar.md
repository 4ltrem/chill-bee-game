---
author: gerard
type: design
status: proposed
decided: 2026-12-08
decision: option A (one more outlet per level, jars fill together at today's pour time, -14% cut retired) plus a compose_variant look round of r1-b's parts on Design Votes; no empty jar left = bottling pauses with honey in the bucket; Terry fits the jars-per-level curve to the bucket batch sizes; the crate is a soft cap that the later Jar Crate Tiers upgrade lifts. Numbers go to Terry before the GDD apply.
description: Spigot Flow fills more jars at once instead of filling one jar faster - each level adds a spigot outlet (Y-branch look), jars fill side by side at today's pour time, outlets with no free empty jar or crate slot stay shut, and the per-jar time cut is retired; counts per level, costs and the pour time go to Terry
---
# Spigot Flow: more jars at once
**Sources:** `GDD.md` (§2 Phase 1 Uncapping & Extraction Minigame: the farm, Building the farm, Ground jars, Stage 2, Stage 3; §3 Tree B: Centrifuge Gearing, Deep Frame, Tool Upgrades After Automation, Income side, Automation; §4 Centrifuge Tiers, Jar Crate Tiers; §5 Leaderboards; §6 Offline Earnings; Glossary), `proposals/balance/spigot-income-balance.md` (ceilings, harvest cycle), `proposals/balance/upgrade-max-levels.md` (by its index line: tool rows max 5 with a per-level icon), `game/specs/0.3.6-after-final-polish.md` (items 6-7, paused), `game/specs/0.3.7-playtest-fixes.md` (items 1, 3, 4), `game/scenes/props/spigot_levels.tscn`, `_meta/drafts/0.3.6/spigot-standalone-shots.json`, `game/PATTERNS.md` (Type Object, Update Method), `game/scripts/centrifuge.gd` and `game_config.gd` (to name the keys this retires).
**Trigger:** Designer, 2026-12-08: the goal of Spigot Flow is "to fill more jars at once"; each level fills more jars at the same time. Today the GDD gives −14% bottling time per level, one jar at a time. Out of scope: where the jars come from (jar-source rework) and the Jar Crate Tiers upgrade (later proposals).

---

## 1. Concept

### What changes in one line
Spigot Flow stops making one jar fill faster. Each level adds an **outlet** (a branch of the spigot, ending in a nozzle) under which one jar fills. All jars under the outlets fill **side by side, at the same pour time per jar as today's level 0**. More outlets, more jars per pour round, shorter bottling per bucket.

### The look today vs the rule
The picked look, spigot r1-b (Y-branches), promoted as `props/spigot_levels.tscn`, has five groups. Counted from the scene's nodes:

| Group | Outlets (Nozzle nodes) | Branches | What the look shows |
|---|---|---|---|
| Level1 | 1 | 0 | single pipe, radius 0.12 |
| Level2 | 1 | 0 | single pipe, radius 0.14 |
| Level3 | 1 | 0 | single pipe, radius 0.16 |
| Level4 | 2 | 2 | short pipe, Y into two |
| Level5 | 3 | 3 | stub, fan of three |

So the picked look was built for the old rule (a wider pipe, then branches). It **does not** match "each level fills more jars": levels 1-3 show one outlet. Any option where each level adds jars needs the look re-composed so each group's outlet count equals its jars at once. The Y-branch style itself (steel branches, spigot-material nozzles) carries over.

### Options

**A. One more outlet per level (recommended).** Jars at once = an entry per level in a config array, rising by at least one every level (the plain reading is 1 at level 0, then one more per level). The Y-branch look is re-composed: each LevelN group gets as many nozzles as that level's jars at once, fanned in an arc in front of the bucket (the Level5 fan of r1-b is the pattern). Pour time per jar stays one config value.
- For: exactly the designer's words; one rule the player reads off the model (count the nozzles = count the jars); the icon tells the level by itself; the level count is data, not code.
- Against: needs a recombination round of the look (`compose_variant.py` recipes from r1-b's parts, not new shapes); at the top levels many jars sit under a one-tile centrifuge, so the fit at the second stop must be checked; outlets beyond the bucket's batch or the crate's free slots do nothing (see §2), which Terry must model.

**B. Keep r1-b as built.** Levels 1-3 keep a per-jar pour cut (the wider pipe), levels 4-5 add outlets (2, then 3 jars at once).
- For: no new art; icons already shot.
- Against: contradicts "each level fills more jars" for three of five levels; two rules in one row (faster, then more), which the Shop row text must explain; keeps the retired-width idea alive in the mechanics.

**C. Straight manifold instead of Y-branches.** One horizontal steel bar under the spigot with N identical nozzles, placed by code at an even spacing from the config count.
- For: the cheapest build (one nozzle mesh, repeated; any count is a data edit); scales cleanly.
- Against: reopens the designer's look pick (r1-b); reads less like a tool upgrade and more like a factory part.

**Recommendation: A.** It is the designer's rule, it keeps the picked Y-branch style, and in the Type Object sense the count per level is one config array: adding or removing a level is a data edit plus one scene group. B is the fallback if no art time is available; C only if the re-composed Y-branch fan does not fit at the top level.

### Buildability (A)
- **Models:** no new shapes. Milo/the compose recipes re-arrange r1-b's pipe, branch and nozzle parts into five groups with the outlet count of each level. Each nozzle carries a jar marker (like the crate's `Slots/SlotN` in 0.3.7 item 4), e.g. `LevelN/Outlets/OutletK`, where a jar lands.
- **Code:** the centrifuge's single `SpigotJar` spot becomes a list of spots read from the active group's markers; the bottling loop fills up to K jars per round instead of one per cycle. The count comes from config; the places come from the scene; a test checks they agree.
- **UI:** none new. The Shop row keeps its layout; its icon changes per level and its line says how many jars fill at once (William writes EN/FR).

## 2. Rules

### Gating, earning, losing
- Bought in the Shop with in-game money, as today (Tree B, tool row, max 5 levels by the accepted rule for tool rows with a per-level icon). Needs a centrifuge; applies to every centrifuge (GDD §3 Automation, unchanged).
- Never lost within a run; resets with the farm at a Reset like every Tree B row. Not a Royal Crystal whitelist item unless the designer adds it.
- Level 0 (not bought) is today's single spigot on `centrifuge.tscn`. Whether the r1-b groups Level1..5 mean bought levels 1-5 (so level 0 is the centrifuge's own spigot) is Decision 1.

### A pour round
1. When extraction ends, bottling starts by itself (unchanged).
2. **Jars this round** = the smallest of: the level's outlets; the whole jars of honey left in the bucket; the crate slots holding an empty jar.
3. That many empty jars leave their slots (each slot is then empty while its jar is out, 0.3.7 item 3) and fly to the outlets, filled in a fixed order (centre first, then outward), so a short round looks deliberate.
4. They all pour for one pour time; the bucket level drops by the round's jars.
5. Each full jar gets its lid and goes to the truck if it is home and has room, else back into the slot it came from (0.3.7 item 3, unchanged per jar). In a round where the truck fills part-way, the jars that fit go to the bed in outlet order and the rest go back to their slots; the Sell icon appears as today.
6. Rounds repeat until the bucket has less than one whole jar; the leftover carries into the next batch (unchanged).

### Fewer empty jars or free slots than outlets
- **Fewer empties than outlets:** only the outlets that get a jar open; the others stay shut (no stream). Honey waits in the bucket for the next round. Nothing is lost.
- **No empty jar at all** (every slot holds a full jar, truck away): today 0.3.7 item 3 keeps a placeholder ("it waits, counted in the `+N` label"). With several outlets, two readings exist: bottling pauses with the honey in the bucket until the truck's return frees slots, or the `+N` overflow keeps taking full jars. This proposal does not pick; it is Decision 2. Either way the rule is per round, not per outlet.
- **Fewer slots in the crate than outlets** (tier 1 half crate smaller than the top level's fan): the extra outlets never all open. That ties Spigot Flow to the future Jar Crate Tiers upgrade (Decision 4).
- **Ground jars (from 0.4, no crate):** the same rule, with the ground places as the slots; their small cap limits the round the same way.
- **Second zoom (0.3.7 item 1):** "no jar filling or waiting to fill" now means no outlet pouring and no jar in flight to or from any outlet.

## 3. Interactions

### GDD lines that change (applied only after the designer accepts)
| GDD place | Today | After (option A) |
|---|---|---|
| §2 farm, line "a centrifuge with a spigot" (and "The centrifuge is a glass bucket with a spigot") | one spigot | unchanged wording; add "Spigot Flow adds outlets to the spigot" |
| §2 Ground jars | full jars beside "its spigot" | unchanged; the ground cap limits a round like crate slots |
| §2 Stage 2, "When extraction is done, bottling starts by itself" | unchanged | unchanged |
| §2 Stage 3, first bullet: "One at a time, a jar flies under the spigot and fills…" | one jar at a time | "Empty jars fly from the jar crate's slots, one under each open outlet of the spigot, and fill together; each round takes the same pour time, while the honey level in the bucket drops. A round fills as many jars as there are outlets, whole jars of honey left and slots holding an empty jar. Each full jar gets its lid and goes onto the truck, or back into its slot while the truck is away." |
| §2 Stage 3, second bullet (truck full, Sell) | unchanged | add: "a round that fills the truck part-way sends the rest back to their slots" |
| §3 Tool Upgrades After Automation: "Gearing does not speed up bottling; bottling speed comes from the Spigot Flow upgrade (… −14% bottling time per level, max level 5 …, so 3.0 s down to 0.9 s per jar; base cost $30, 1.30x growth, $269 in all; it lifts the bottling ceiling…)" | −14% per level, one jar | "Gearing does not speed up bottling; Spigot Flow fills more jars at once: each level adds one outlet (jars at once per level, pour time, costs and max level: values TBD, Terry; max level 5 by the tool-row rule). It lifts the bottling ceiling to meet the fill and truck ceilings." The old values move to history |
| §3 Income side: "harvesting one hive takes about 40 s against its 60 s fill" | from the one-jar chain | re-derived by Terry (the bottling share of the bucket shrinks) |
| §3 Automation: "Gearing and Spigot Flow need a centrifuge and apply to every centrifuge" | unchanged | unchanged |
| §4 Centrifuge Tiers: "Separate from Gearing (crank) and Spigot Flow (bottling)" | unchanged | unchanged; add that a bigger bucket makes the top outlets count (see Bucket batch) |
| §4 Jar Crate Tiers | jars held, truck load | add: "a round can use at most the slots holding an empty jar" (tier values stay TBD, later proposal) |
| Glossary, Farm & Harvest | no entry | add **Outlet**: one branch of the spigot that fills one jar; Spigot Flow adds outlets. Add **Pour round**: one set of jars filling together |

### Honey flow and bottling time
- Bottling time per bucket = (number of rounds) × (pour time + the jars' flight), where rounds = the bucket's whole jars ÷ jars at once, **rounded up**. Rounding up matters: with today's batch of 4 jars (2 frames × 2 jars), 3 outlets take as many rounds as 2. Terry's model must use the rounded form, not jars ÷ outlets.
- The bucket's honey level drops in steps of K jars per round, not one jar.
- Pour streams: one per open outlet. `pour_stream_radius` no longer scales with the spigot's x scale (the width is retired); each stream uses the base radius.
- Visual-only times (lid hold, a small stagger so the jars don't land in one frame) stay out of the gameplay clock, as `jar_lid_seconds` does today.

### Bucket batch (Deep Frame, Centrifuge Tiers)
Outlets beyond the bucket's whole jars never open. At base the batch is small, so the top levels add nothing until Deep Frame (2 → 5 jars per frame) or a Centrifuge Tier raises the batch. This is the main balance risk: a bought level that does nothing reads as a broken upgrade. Options for the designer (Decision 3): accept it and let Terry price the top levels late; gate the top levels behind Deep Frame; or let Terry pick a count curve that fits the batch sizes.

### Harvest loop pacing
- Today's cycle: crank, then bottling one jar at a time; Spigot Flow is an early buy that shortens the bottling share. Under A the first level already halves the rounds of a base bucket, a bigger first step than −14%. That moves when the chain stops binding and so may move Auto-Sell and the course victory minute (both provisional). Terry re-checks both; placeholders err slow.
- Phase 1 feel: fewer, fuller pours; the player waits less at the second stop. Fits "no harvest step needs rapid tapping".

### Crate and truck delivery
- The truck fills in bursts of up to K jars. With today's provisional truck load, a round can straddle a full truck (handled in §2 rule 5).
- Jars out at the outlets reserve their slots (0.3.7 item 3), so a crate with S slots supports at most S outlets; the free slots for a round shrink as full jars wait for the truck. Faster Delivery (now 5 levels in the 0.3.6 build; the GDD still says max 4, a separate fix) frees slots sooner.

### Economy
- The row changes from a time cut to a count. Its total effect at max must still lift the bottling ceiling to the fill and truck ceilings and not far past them, by the accepted rule for setting a row's total effect. Because each level adds a whole jar, the effect grows in large steps; Terry may lengthen the base pour time or re-price the row to keep the ceilings meeting.
- Sale value per jar, fill rate and Artisanal Branding are unchanged.
- No purchase or premium currency touches the row; nothing for Connie here.

### After automation and offline (Update Method)
- The motor and the auto-scraper are unchanged. `gearing_post_auto_cut_includes_bottling` (Gearing's after-automation cut shortening bottling, default off) shortens the pour time of a round, if Terry keeps it.
- Offline and skipped waits: the chain rate is closed form (a bucket's whole jars ÷ (crank time + rounds × (pour time + flight))), capped by the fill and truck ceilings, so catch-up is **one computed step** per biome, never replayed rounds.

### Run times, rush gap and leaderboards
- At the hour scale, Spigot Flow only matters if the bottling chain binds. If Terry keeps the max-level chain at or above the fill and truck ceilings (as today), stations are capped by fill and truck, and run times and the rush gap do not move.
- If the new curve leaves the chain below those ceilings at max, per-station and per-tile output fall. The rush (one biome, space-limited) feels that more than the normal route (stacking), so the rush gap rises: safe for new players, but Terry must re-check that veterans stay within about 0.95-1.05.
- Leaderboards are opt-in and post-launch; the row is bought with in-game money only, so the purchase-status split is untouched. No stored run times exist yet; the content version is unchanged.

### Icons (spigot_flow 1-5)
- Each icon shows the level's group alone, so the outlet count on the icon is the jars at once. Under A the five icons are re-shot from the re-composed groups with the same recipe file (`_meta/drafts/0.3.6/spigot-standalone-shots.json`, same fit on Level5 and same offsets), a data re-run. Under B the existing `spigot_flow_1..5.png` stand.
- The Shop keeps today's single icon until the new look is on the centrifuge (0.3.6 item 7's rule).

### Dev mode and config
Every number is a config key, read when used, live in the Dev panel:
- New: jars at once per level (an array, one entry per level 0..max), a visual-only landing stagger.
- Kept: max level, base cost, cost growth, pour time per jar, jar flight time, lid hold, the jar drop under the spigot (now per outlet marker).
- Retired: `spigot_flow_cut_per_level` (the per-level time cut) and `spigot_widen_per_level` (already retired by the designer).
- Dev panel: a Spigot level setter (the test hook `spigot_level_override` exists) so the designer sees each group, jar count and round live.
- A test checks that each LevelN group's outlet markers number at least the config's jars at once for that level; the code never opens more outlets than markers.

### Facts
No real-world claim is made. If the Bee Journal or onboarding ever says how real honey is bottled (for example multi-gate bottling tanks), William checks it with Ruth first.

## Impact table
| System | Effect | Risk |
|---|---|---|
| Bottling (Stage 3) | K jars per pour round instead of one; per-jar time cut retired | Medium: centrifuge bottling loop and jar spots change; second-zoom exit (0.3.7 item 1) must count every outlet |
| Spigot look (`spigot_levels.tscn`) | groups re-composed so outlets = jars at once (A) | Medium: top-level fan must fit under the bucket and at the second stop |
| Icons spigot_flow 1-5 | re-shot from the new groups by the existing recipe | Low |
| Jar crate slots (0.3.7 item 3) | a round uses only slots holding an empty jar; jars out reserve slots | Medium: small tier 1 crate can cap the top levels |
| Bucket batch / Deep Frame / Centrifuge Tiers | outlets above the batch never open | High: bought levels that do nothing until Deep Frame |
| Truck and Auto-Sell | bursts of K jars; part-filled rounds return to slots | Low |
| Harvest pacing (Auto-Sell, victory minute) | first levels are bigger steps than −14% | Medium: Terry re-checks both minutes |
| Economy ceilings | row total effect must still meet fill and truck | Medium: whole-jar steps are coarse |
| Run time, rush gap, leaderboards | none while the chain stays above fill and truck at max | Low, unless the chain ends below them |
| Offline catch-up | closed-form chain rate, one step | Low |
| Dev mode / config | one array added, one key retired | Low |
| GDD text | §2 Stage 3, §3 Spigot Flow and Income side, §4 crate, Glossary | Low |

## Parameters for Terry
Names in `UPPER_SNAKE_CASE`; the config key it would become is in brackets.
1. `SPIGOT_JARS_AT_ONCE[level]` (`spigot_jars_at_once`): outlets, so jars filling together, at each level 0..max; each entry above the one before (designer's rule).
2. `SPIGOT_FLOW_MAX_LEVEL` (`spigot_flow_max_level`): highest level; 5 by the tool-row rule unless the designer changes it.
3. `SPIGOT_FLOW_BASE_COST`, `SPIGOT_FLOW_COST_GROWTH` (`spigot_flow_base_cost`, `spigot_flow_cost_growth`): the row's price curve, re-priced for a count instead of a cut.
4. `BOTTLING_SECONDS_PER_JAR` (`bottling_seconds_per_jar`): pour time of one round, the same at every level; the lever if whole-jar steps overshoot the ceilings.
5. `JAR_FLY_SECONDS` (`jar_fly_seconds`): flight crate to outlet and outlet to truck or slot; part of each round in the chain model.
6. `SPIGOT_JAR_STAGGER_SECONDS` (`spigot_jar_stagger_seconds`): visual gap between jars landing in one round; must stay out of the chain time (confirm).
7. `CENTRIFUGE_CAPACITY_FRAMES` and `FRAME_JARS` (existing): the bucket batch, which decides how many outlets ever open (rounded-up rounds).
8. `CRATE_SLOTS[tier]` (from the crate scene's markers, 0.3.7 item 4): the cap on a round's jars; needed now for tier 1, the other tiers in the later crate proposal.
9. `TRUCK_CAPACITY_JARS`, `TRUCK_TRIP_SECONDS` (existing): check the truck ceiling against the new chain and the part-filled-round rule.
10. `GEARING_POST_AUTO_CUT_INCLUDES_BOTTLING` (existing): whether Gearing's after-automation cut shortens a round.
11. Re-check outputs: the minute of Auto-Sell and of the course victory, the post-victory income cap, the chain vs fill vs truck ceilings at max, and the veteran rush gap if the chain ends below fill or truck.

Retired: `SPIGOT_FLOW_CUT_PER_LEVEL`, `SPIGOT_WIDEN_PER_LEVEL`.

## Decisions needed from the designer
1. **Option and level meaning:** A (one more outlet per level, look re-composed), B (keep r1-b: wider pipe for levels 1-3, then 2 and 3 jars) or C (straight manifold)? And are r1-b's groups Level1..5 the bought levels 1-5 (level 0 = today's spigot on the centrifuge), so level 5 shows at least six outlets under A?
2. **No empty jar left** (every slot holds a full jar, truck away): bottling pauses with the honey in the bucket until slots free up, or the 0.3.7 `+N` overflow placeholder keeps taking full jars?
3. **Outlets above the bucket batch:** accept that top levels open no extra jars until Deep Frame or a bigger centrifuge (Terry prices them late), gate them behind Deep Frame, or let Terry choose a count curve that fits the batch sizes?
4. **Outlets above the crate's slots:** must the tier 1 half crate have at least as many slots as the top level's outlets, or is the crate a soft cap that the later Jar Crate Tiers upgrade lifts?
5. **Look round:** if A, a recombination round of r1-b's parts (2 to 6 nozzles, fanned) on the Design Votes page before 0.3.6 items 6-7 resume, with the fit at the second stop as the check?
