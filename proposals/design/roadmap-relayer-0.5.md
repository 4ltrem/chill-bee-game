---
author: gerard
type: design
status: proposed
description: Roadmap re-layered from what 0.4 actually built - 0.5 build from the start (free grid, bee carry, several hives, install fee, save v2), 0.6 grid growth (land, flower units, crate and centrifuge tiers, bee rendering), 0.7 Meadow habitat; five open gaps as designer decisions and Terry's parameters per build
---
# Roadmap re-layered after 0.4: builds 0.5-0.7
**Sources:** `GDD.md` (§1 Phase 1-3; §2 intro, "Building the farm", Stages 1-3; §3 Tree A, Tree B, Tree C incl. First slice, Hive Balance, Habitat Synergy, Native Bee Species; §4; §5; §6; §7; §9; Technical Constraints; Glossary, all tables), `proposals/design/roadmap.md` (all; status accepted 2026-12-12 "as is for now", decision 1 Settled note at :214-215, decision 4 at :222-223), `proposals/design/build-from-start-r2.md` (all, esp. §2.2, §2.4-§2.6, §2.8, §3, Designer's answers 1-8), `game/specs/0.4-full-automation.md` (all), `proposals/design/ui-screens.md` (§2, decisions 4-5), `proposals/balance/_index.md`, `proposals/balance/0.4-automation-recheck.md` (Summary and main findings only), `game/PATTERNS.md` (Type Object; Update Method and Game Loop), `MILESTONES.md` (M6 rows), `_meta/memory/session-handoff.md` (0.4 run state).
**Trigger:** orchestrator, 2026-12-13 (AFK queue item 4): re-layer the builds after 0.4 to `build-from-start-r2.md` §2.8, starting from what 0.4 actually delivered; 0.5, 0.6, maybe 0.7, with rows, moves and reasons; open gaps (multi-hive harvest, watering = roadmap decision 4, `ui-screens.md` decision 5) as decisions; Terry's parameters per build.

---

## 1. Assumptions: what 0.4 actually delivered

**0.4 built the roadmap's old layer 1, not r2 §2.8's.** The 0.4 spec's sources are `roadmap.md` §2.1 Layer 1 rows 1-6, 8, 9 (spec :7, :14), approved by the designer on 12/12. The run finished on 12/13 with every goal built and the final suite green (handoff, 12/13 01:40). The designer has not play-tested it yet.

| r2 §2.8 row | r2 put it in | 0.4 actually | Now |
|---|---|---|---|
| N1 start state (hive + truck, `STARTING_MONEY`) | 0.4 | not built (centrifuge and crate still pre-built) | open |
| N2 raw comb, hive pile, "Sell raw comb" pill | 0.4 | not built | open |
| N3 centrifuge/crate builds, ground jars, "Needs centrifuge" gates | 0.4 | not built | open |
| N4 several hives, per-hive fork icon, per-placement framing, per-hive buffer | 0.4 | not built (one hive) | open |
| N6 bee carry (range, rate, lanes, close zone, split) | 0.4 | not built (cells still fly to bucket or centrifuge pile, `load_pile`) | open |
| 11 Build mode (place, move, range preview) | 0.4 | not built; spec: "Build › Open waits for Build mode (0.5)" | open |
| 13a extra Langstroth hives; 14a crate tier 1 as a build | 0.4 | not built | open |
| 9 save and load, offline 4 h, Welcome back | 0.4 | **built** (save v1: one hive, fixed layout; offline as one closed-form step, spec item 11) | done; v2 needed |
| 16 Android export | 0.4 (recommended) | not built | open |
| 1-5, 8 Long Fork, motor, auto-scraper, pause end, Deep Frame, Overflow Storage | 0.5 | **built** in 0.4 | done |
| 6 Artisanal Branding + summary line | 0.5 (could ride 0.4) | **built** in 0.4 | done |
| (GDD §3 Automation) flat install fee per unit built after automation | 0.5 | explicitly deferred: "one hive and one centrifuge until 0.5" (spec :21) | open |
| N7 centrifuge tiers 2-3 | 0.5 | not built | open |
| 10 Heated Fork clean cut | held | held (undefined) | held |
| 12 land, 13b flower units, 14b crate tiers 2-3, 15 bee rendering | 0.6 | not built | open |
| (not in either) Shop split into 7 tabs | — | built (0.4 item 13) | done |

So r2's two first layers swapped places: its layer 2 (automation) is done, and its layer 1 (build from the start) is entirely ahead of us.

**GDD drift to fix when this is applied (listed, not edited):** GDD.md labels as "from 0.4" things 0.4 did not build: §2 :72 ("Until 0.4 the centrifuge and the crate are already built"), :81, :83; §3 Tree A :99-100; §4 :163; §7 :201; §9 :215. Some text is also out of date now that 0.4 shipped: §7 :205 ("Until a save system exists … wait for saving"), §9 :217 (Shop tabs, now seven), and §1 :57 ("opens from upgrade mode (UI TBD)", answered for the zooms by Tools). `MILESTONES.md` M6's cost row (:34) still reads "0.4 build from start, 0.5 automation". These label changes follow from decision 1.

**Other assumptions:**
- Settled, not reopened: everything in r2's Designer's answers 1-8, roadmap decisions 2, 3 and 5, and the 0.4 spec as built.
- Terry's `0.4-automation-recheck.md` (proposed) is waiting for the designer. Its finding (3) bears on layering: the one-hive slice is maxed at about 43 min, and **the truck (0.833 jars/s) then caps everything**. More hives in 0.5 therefore hit the truck ceiling sooner (see §2.5).
- Cost words (S/M/L/XL) as in `roadmap.md` §1. MILESTONES estimates r2's layer 1 at about 385 goal-agent runs, so XL.

## 2. Options and recommendation

| Option | 0.5 | 0.6 | 0.7 | Slice (reset) | For | Against |
|---|---|---|---|---|---|---|
| **A. One theme per build (recommended)** | build from the start (r2 layer 1) + install fee + save v2 + Android | grid growth: land, flower units, crate tiers 2-3, centrifuge tiers 2-3, bee rendering | Meadow habitat: Health + Hive Balance, Synergy, native bees, Journal, Habitat sheet, watering | 0.10 | small, ordered specs; each build is playable; the station-capacity models (crate and centrifuge tiers) share one Milo round | the slice slips one number past MILESTONES' 0.9 |
| B. MILESTONES' fold | as A | grid growth + habitat together (MILESTONES ~255 runs) | research | 0.9 | keeps the M6 plan and version numbers | 0.6 is an L/XL spec mixing two systems; Hive Balance then lands in the same build as the land it depends on, so neither can be play-tested alone |
| C. Split the XL | Build mode, start state, raw comb, several hives fed only in the close zone (no bee carry) | bee carry, range, lanes, split, centrifuge tiers | grid growth; habitat 0.8 | 0.11 | smallest runs | Flight Endurance's range arrives a build late; hives outside the close zone are raw comb only for a whole build, which feels harsh against G2; everything gets tuned twice |

**Recommendation: A.** It follows r2 §2.8's order for what is left and adds one system per build. 0.5 is still XL. If that is too big, split it at **spec** level (0.5.0 Build mode, start state, raw comb and several hives; 0.5.1 bee carry and lanes), as 0.2/0.2.1 did. That cut is an orchestrator call and changes no layer. The version number (A vs B) is a scheduling choice, so it is decision 1.

### 2.1 Build 0.5 "Build from the start"

Playable as: a new farm starts with a hive and a truck. The player builds the centrifuge, then the crate, then more hives. Bees carry comb along lanes. Automation (from 0.4) now equips every unit.

| # | Feature | GDD section | Depends on | Blocking TBD | Moved from → why |
|---|---|---|---|---|---|
| 11 | Build mode: Build icon, sheet, place (tap unit, tile, Confirm), free move, range honeycomb preview, guardrail G1-G9 | §4 Build Mode from the Start; §9 Farm View; board 6 | none | none (design settled in r2) | r2 0.4 → 0.5: 0.4 built automation instead |
| N1 | Start state: hive + truck on a small grid, `STARTING_MONEY`; Dev toggle "legacy start" | §2 Building the farm | 11 | number-only | r2 0.4 → 0.5 |
| N3 | Centrifuge and crate tier 1 as builds; build order; "Needs centrifuge" gates on Gearing/Spigot/motor; ground jars to `GROUND_JAR_CAP` | §2 Ground jars; §3 Tree B Automation; §4 | N1 | number-only | r2 0.4 (N3, 14a) → 0.5 |
| N2 | Raw comb: hive pile, "Sell raw comb" pill, full value once a centrifuge reaches it | §2 Raw comb; Glossary | N3 | number-only; real-world price claim unchecked (Ruth/William; text gives a game reason) | r2 0.4 → 0.5 |
| N4 + 13a | Several hives (Langstroth tier 1): per-hive fork icon and meter, per-hive buffer, runtime zoom framing (close zone), spacing rule | §2 Several hives, Stage 1; §4 | 11, N3 | **design: decision 2** (split, Spin icon, truck, entry to automated units) | r2 0.4 → 0.5 |
| N6 | Bee carry: range from Flight Endurance, carry rate from Worker Swarm Count, close zone, lanes, split across centrifuges in range; Flight Endurance re-priced | §2 Bee carry; §3 Tree A; Glossary | N4 | number-only; split mechanics in decision 2a | r2 0.4 → 0.5 |
| A1 | Automation per farm + flat install fee: each hive built after the auto-scraper gets its gantry, each centrifuge after the motor its motor, for the fee | §3 Tree B Automation | 0.4 motor/scraper, N4 | number-only | deferred by the 0.4 spec (:21) → 0.5: needs a second unit |
| 9b | Save v2: tile positions, every unit, each hive's frames/buffer/pile, lanes recomputed on load; **v1 saves migrate** (decision 3); offline summed per hive in one computed step | §6; §5 Run Tracking (format versioned) | 11, N4 | none | new: 0.4 wrote v1 for one fixed layout |
| C1 | The course slice on a build-mode farm: six fixed patch slots, "nothing lowers Health", the victory screen | §3 Tree C First slice; §7; §9 Welcome and Victory | 11 | **design: decision 3** | new: the slice assumes a fixed layout |
| N5 | Guide/lore text: first build, bees-carry line, crate beat, range hint (William, then Clara), before the spec | §7 | none | guide not chosen (play-test) does not block: the beats are shared lines | r2 "before the 0.4 spec" → before the 0.5 spec |
| 16 | Android export for phone play-tests (sideload) | Audience; Technical Constraints | none | test-device models TBD (profiling only) | roadmap 0.5 → r2 0.4 → 0.5: one-thumb placement and icon spacing need a real phone |

Cost: XL. No new models: ghost material, range tiles, lane dots and the price label (r2 §1). Hive tier 1 is the existing hive.

### 2.2 Build 0.6 "Grid growth"

Playable as: buy land, place flower units and bigger crates and centrifuges. The farm outgrows the starting grid.

| # | Feature | GDD section | Depends on | Blocking TBD | Moved from → why |
|---|---|---|---|---|---|
| 12 | Land expansion (buy plots at the grid's edge; pan/zoom over a larger farm) | §4 Indefinite Expansion; §9 | 11 | number-only (cost growth); plot shape is a Bob/Patricia layout call | roadmap 0.5 → r2 0.6 → 0.6: G1, growth comes from land |
| 13b | Flower units, tier 1 (wild patch): bought and placed; take over the six fixed slots (decision 3) with the first-slice Health rule unchanged | §4 Hive & Flower Units; §3 Tree C | 11, 12 | number-only; flower names stay generic until fact-checked (William, a conservation partner) | roadmap 0.5 → r2 0.6 → 0.6 |
| 14b | Jar crate tiers 2-3 (2 and 3 tiles in a row), same-spot upgrade, bigger truck load | §4 Jar Crate Tiers | N3 | number-only | r2 0.6 → 0.6; it is also the answer to the truck ceiling (§2.5) |
| N7 | Centrifuge tiers 2-3, same-spot replacement, one-tile footprint, trade-in | §4 Centrifuge Tiers | N3 | number-only; the tier gate (research or Gearing level) is Terry + designer | r2 0.5 → 0.6: same Milo round as 14b; Deep Frame (0.4) already raises the wish |
| 15 | Bee rendering plan: capped crowd, MultiMesh, counter, denser trails, carry bees per lane | Technical Constraints | N6, 12 | visual cap set by profiling (Quinn), not a spec blocker | r2 0.6 → 0.6; needs the Android build (16) |
| 10 | Heated Fork clean-cut bonus | §3 Tree B | Heated Fork | design: "what counts as a clean cut" | stays held; rides any build once defined |

Cost: L (four new models: crate tiers 2-3, centrifuge tiers 2-3, via Milo's colorbox variants first).

### 2.3 Build 0.7 "Meadow habitat"

Playable as: flowers raise Habitat Health, hives without enough flowers lower it, Synergy rises, and Meadow native bees arrive, leave and fill the Journal.

| # | Feature | GDD section | Depends on | Blocking TBD | Moved from → why |
|---|---|---|---|---|---|
| 17 | Flower patch upgrades (Tree C), raising Habitat Health | §3 Tree C Flower Patches | 13b | number-only; flower names fact-check (William, partner) | roadmap 0.6 → 0.7 |
| W | Watering: manual can like the fork, automated by bees carrying water to sprinklers | §1 Phase 1; Executive Summary | 13b, 17 | **design: decision 4** (needs its own Gerard proposal) | roadmap row 17's hold → its own row |
| 18 | Habitat Health with Hive Balance on (hives without enough flowers lower it) | §3 Hive Balance; Glossary | 13b, N4 | number-only; save rule for hives placed before it (decision 3) | roadmap 0.6 → 0.7 |
| 19 | Habitat Synergy level (Meadow) | §3 Habitat Synergy | 18 | number-only | roadmap 0.6 → 0.7 |
| 20 | Meadow native bees (sweat, leafcutter, bumble bee visitor): arrive, leave, return; capped per-biome bonus | §3 Native Bees, Species | 18, flower types | values provisional; species facts to be fact-checked by William and a conservation partner (blocks launch, not the build); Ruth's sources are queued | roadmap 0.6 → 0.7 |
| 21 | Bee Journal: every Meadow species, found / "?", sources in-game | §3 Bee Journal; board 9 | 20 | partner review before launch | roadmap 0.6 → 0.7 |
| 22 | Habitat sheet (board 7, habitat half) | §9; `ui-screens.md` board 7 | 18-20 | **design: decision 5** | roadmap 0.6 → 0.7 |

Cost: M-L (bee variants; the Journal pipeline exists). After 0.7: research 0.8, capstone 0.9, reset 0.10 (each one step later than `roadmap.md`, unchanged inside).

### 2.4 Rules (gated, earned, lost, reset)

r2 §2.4's table stands. This proposal adds:
- **Install fee (A1):** charged once per unit built after its machine is owned. Units owned before the machine are equipped at purchase for free. Never refunded, since there is no demolish (G5). On reset everything is rebuilt; the machines cannot be pre-bought (§1 Phase 3).
- **Flower units (13b):** the first-slice patch row becomes a placed unit. Health per unit is unchanged until 0.7, and nothing lowers Health until Hive Balance turns on (decision 3).
- **Crate and centrifuge tiers:** same-spot upgrade. A crate tier needs its free tiles in a row touching the centrifuge, and the preview shows a blocked tile otherwise (G3, G7). Nothing is lost on an upgrade: the jars move into the new unit.
- **Land:** bought, never lost in a run. Reset starts a new world at the starting grid unless a Crystal "starting land" option exists (whitelist, still held, roadmap decision 3).

### 2.5 Interactions

- **Truck ceiling (Terry's finding 3).** One truck already caps a maxed one-hive farm. Several hives in 0.5 multiply fill, not truck throughput, so hive income flattens early. Crate tiers (0.6) are the GDD's lever ("a bigger truck load"). In 0.5 Terry should price hives so the truck ceiling is reached about when 0.6 arrives, not two hives in. If that cannot be done, crate tier 2 moves into 0.5 (it has one model).
- **Harvest and framing.** Runtime framing (r2 answer 8) has to include Deep Frame's taller frames (0.4 `deep_frame_zoom_size`) and the Long Fork head. Quinn's overlap check runs on random layouts at Deep Frame 3.
- **Automation (0.4) on N units.** The auto-scraper becomes one gantry per hive (the 0.4 prop sits on the one hive). The capacity pause still ends farm-wide once both machines are owned (GDD §3). A hive built after the scraper but before its fee is paid cannot exist, because the fee is part of its price.
- **Offline (Update Method).** 0.4's offline step is a closed-form formula. In 0.5 it stays **one computed step**: each hive advances by the capped elapsed time (fill → buffer → stop, or sell-through when fully automated), the per-hive results are summed, and carry is a rate (r2 R6). Split hives send their share to each centrifuge. Habitat (0.7) is state-driven with no timers, so on load it is evaluated once and native bees arrive or leave from the loaded state, with no replay. Watering must keep that true (decision 4).
- **Data, not code (Type Object).** Hive, flower, crate and centrifuge tiers, and land plots, should each be one data entry (footprint, cost base and growth, capacity or production, scene path), so higher tiers in 0.6 and research tiers in 0.8 are config edits plus a model. Meadow species in 0.7 are data plus Journal text. How Patricia shapes the resource is her call.
- **Phase 2.** Still triggered by the first automation purchase (0.4). Building units is not automation.
- **Rush gap (Terry).** Building from the start adds the same opening to every run. The per-biome centrifuge and crate raise ΔF on the normal route and lower the rush gap (r2 §2.5a). Land and density (0.6) may favour a Meadow-only rush if range rewards packing (r2 §2.5b). Hive Balance (0.7) is the counterweight: a dense rush needs flowers too. Only Meadow exists until Alpine, so `RUSH_GAP_TARGET` cannot be measured. Terry keeps the standing G checks per build and re-derives ΔF with the per-biome build.
- **Leaderboards (opt-in).** No run times exist before the reset build. Save v2 should already carry a format version and a content-version field, so the reset build's run-tracking fields extend it without a migration. Slice runs must carry their own content version (`roadmap.md` §2.3). Layout skill changes run times, which is fair on opt-in boards. A change to `STARTING_MONEY`, build costs or range after launch must be logged with the run-tracking fields.
- **UI clutter (720 × 1280).** N fork icons, one Spin icon per centrifuge (decision 2b), lanes and the Build icon. The spacing rule and Quinn's randomised overlap check (r2 §2.5) come in 0.5, and the touch test runs on the Android build.
- **Compliance.** Nothing new for Connie: saves are local and the Android build is sideloaded. The Welcome back copy review is already queued.
- **Real-world facts (to check, not stated).** Bees carrying comb is in-world magic. "Raw comb sells low" is a game rule (real cut comb may sell higher; unverified, Ruth/William). Meadow flower names and species facts await William and a conservation partner. Watering text must not imply real watering needs for native wildflowers without Ruth's sources.

### 2.6 Impact table

| System | Effect | Risk |
|---|---|---|
| Harvest (§2) | hive pile + bee carry replace `load_pile` and the centrifuge pile; per-placement framing (0.5) | `main.gd`'s one-hive and one-pile assumptions; framing with Deep Frame on random layouts |
| Build mode and grid (§4, §9) | new in 0.5; land in 0.6 | the largest item; one-thumb placement untested until the Android build |
| Automation (0.4) | per-unit gantry and motor, install fee | the 0.4 props assume one hive and one centrifuge |
| Economy | hives multiply fill; truck caps income | dead levels and flat income until crate tiers (0.6) |
| Save | v1 → v2 migration in 0.5; v3 likely in 0.7 (Health/Balance state) | a broken migration loses a tester's farm; Quinn tests v1 files |
| Course slice | fixed slots and victory rework (0.5-0.6) | the victory screen is the course's ending; changing it changes the itch demo's story |
| Tree C | flowers placed in 0.6, habitat rules on in 0.7 | Hive Balance arriving after hives exist needs a gentle switch-on |
| Rush gap / leaderboards | ΔF per biome; density lever | unmeasurable until Alpine; logging needed after launch |
| Performance | carry bees, N hives, larger farm | `CARRY_BEES_VISIBLE_MAX`, then the bee rendering plan (0.6) and profiling |
| GDD and MILESTONES | "from 0.4" labels become "from 0.5"; slice at 0.10 (A) or 0.9 (B) | stale labels mislead the next spec until applied |

## 3. Parameters for Terry (no values)

Before any of these: the designer's answers on `0.4-automation-recheck.md` (auto-scraper seconds, Artisanal gate, Overflow cost, `offline_efficiency`), because every 0.5 number sits on them.

**0.5**
1. `STARTING_MONEY`, `CENTRIFUGE_BUILD_COST`, `EXTRA_CENTRIFUGE_COST_BASE`, `EXTRA_CENTRIFUGE_COST_GROWTH`.
2. `CRATE_BUILD_COST`, `GROUND_JAR_CAP`.
3. `RAW_COMB_PRICE_RATIO`, `RAW_COMB_TRUCK_SPACE`.
4. `HIVE_BUILD_COST_BASE`, `HIVE_BUILD_COST_GROWTH`, priced so the truck ceiling is reached about when crate tiers arrive (§2.5).
5. `BEE_CARRY_RANGE_BASE_TILES`, `BEE_CARRY_RANGE_PER_FE_LEVEL`, `BEE_CARRY_RANGE_MAX_TILES`, `CELL_FLY_RANGE` (close zone, about 1-2 tiles per the designer).
6. `BEE_CARRY_RATE_BASE`, `BEE_CARRY_RATE_PER_WSC_LEVEL`, `BEE_CARRY_SECONDS_PER_TILE`; the split rule's throughput effect (decision 2a).
7. Flight Endurance re-price now that it carries range (`FLIGHT_ENDURANCE_MAX_LEVEL` is 10 by `upgrade-max-levels.md`; confirm or change).
8. `GRID_START_W`, `GRID_START_H` (with Bob's framing).
9. `MOTOR_INSTALL_COST`, `AUTO_SCRAPER_INSTALL_COST`, and the cost of the Nth hive including the fee.
10. `OVERFLOW_HIVES_PER_HIVE` and `offline_efficiency` checked with N hives against the 4 h cap.
11. `TRUCK_CAPACITY_JARS`, `TRUCK_TRIP_SECONDS` with one truck serving N centrifuges.
12. Pacing: `TIME_TO_CENTRIFUGE`, `TIME_TO_CRATE`, `TIME_TO_SECOND_HIVE`, `TIME_TO_SECOND_CENTRIFUGE`; Auto-Sell and the course victory re-checked with builds first (the "no win before a normal Auto-Sell" floor).
13. Rush-gap inputs: ΔF with a centrifuge and crate per biome.

**0.6**
14. `LAND_COST_BASE`, `LAND_COST_GROWTH`, `LAND_PLOT_TILES`.
15. `UNIT_COST[flower][1]`, `UNIT_FOOTPRINT[flower][1]`, `FLOWER_UNIT_HEALTH[1]` (carrying the first slice's +15), `UNIT_FOOTPRINT[hive][1]`.
16. `CRATE_TIER_JARS[t]`, `CRATE_TIER_TRUCK_LOAD[t]`, `CRATE_TIER_COST[t]`.
17. `CENTRIFUGE_TIER_CAPACITY_FRAMES[t]`, `CENTRIFUGE_TIER_COST[t]`, `CENTRIFUGE_TRADE_IN_RATIO`, `CENTRIFUGE_TIER_UNLOCK[t]` (gate with the designer).
18. `BEE_VISUAL_CAP` (with Quinn's profiling on the Android build).
19. Rush-gap input: the layout-density effect of land and range in a Meadow-only rush.

**0.7**
20. `HABITAT_HEALTH_PER_FLOWER[tier]`, `FLOWER_UPGRADE_COST`, `HIVE_BALANCE_PENALTY`, `HIVE_BALANCE_FLOWERS_PER_HIVE`.
21. `SYNERGY_THRESHOLD[biome]` (Meadow).
22. The Meadow values in `native-species-balance.md`, confirmed against the real economy.
23. If decision 4 is accepted: `WATERING_LEVEL_MAX`, `WATERING_HEALTH_PER_LEVEL`, `SPRINKLER_COST`, `SPRINKLER_RANGE_TILES`, `WATER_CARRY_RATE`.

Not Terry's (Bob/Patricia config): `MIN_HIVE_SPACING_TILES`, `CARRY_BEES_VISIBLE_MAX`, `CENTRIFUGE_FOOTPRINT` (fixed at 1), lane and ghost looks, plot framing.

## Decisions needed from the designer

Also needed before the 0.5 spec: the 0.4 play-test and Terry's 0.4 recheck answers, William's N5 text with Clara's check, Ruth/William's raw-comb check, and Terry's 0.5 run.

1. **Layering.** A: 0.5 build from the start, 0.6 grid growth, 0.7 Meadow habitat; slice (reset) at 0.10. B: MILESTONES' fold (0.6 = grid growth + habitat), slice stays 0.9. C: split 0.5 into close-zone-first and bee carry, slice 0.11. **Recommended: A**, with 0.5 cut into 0.5.0/0.5.1 specs if the run is too big.
2. **Several hives: the harvest rules the GDD leaves open.** The GDD settles one fork icon per hive and the split, but not:
   (a) *How the split works:* **recommended:** each cell goes to the in-range centrifuge with room, in turn, and skips full buckets, so no bucket idles while another has room.
   (b) *The second stop:* **recommended:** one Spin icon per centrifuge, the camera frames that centrifuge and its crate, and the motor (0.4) spins each by itself.
   (c) *One truck, several crates:* **recommended:** the truck loads from every crate and every set of ground jars while home, and one Sell sells the whole load.
   (d) *Opening an automated unit (`ui-screens.md` decision 4's open "Build › Open"):* **recommended:** drop Build › Open. As in 0.4, the hive's Harvest icon still opens its zoom, with Tools inside, and GDD §1's "opens from upgrade mode" line is rewritten to match.
3. **The course slice and old saves on a build-mode farm.** **Recommended:** a 0.4 save (v1) migrates to v2 with its centrifuge, crate and hive on legacy tiles, while new farms start empty. The six fixed patch slots and "nothing lowers Health" stay through 0.5. In 0.6 the slots become placed flower units. Hive Balance switches on in 0.7, with hives placed before it judged from 0.7 on, never back-charged. The victory screen stays as a once-per-world milestone (the save already keeps `thriving`) until the habitat build replaces it with Synergy.
4. **Watering (roadmap decision 4: "give it a rule").** **Recommended:** flower units ship in 0.6 unwatered, and watering lands in 0.7 after its own Gerard proposal. Shape for that proposal: a watering can used like the fork raises a patch's watering level (more Habitat Health). Bees carrying tiny buckets to sprinklers automate it later, mirroring fork → auto-scraper. Watering never wilts, has no timer and never decays (G5, "no growth timers"), so offline needs no catch-up. Alternative: drop watering from the GDD text.
5. **Habitat and Refinery: one sheet or two (`ui-screens.md` decision 5).** **Recommended: two.** The Habitat sheet (board 7, habitat half) ships alone in 0.7. The Refinery opens its own panel by tapping its placed unit when the capstone build arrives, so 0.7 builds no half-empty Refinery section and the Refinery reads as a machine on the grid.
