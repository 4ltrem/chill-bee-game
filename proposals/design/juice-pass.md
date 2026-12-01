---
author: gerard
type: design
status: applied
decided: 2026-11-30
decision: instructor feedback on 0.3.2; ranked first cut (8 effects) built after 0.3.3 item 17's FPS fixes, a Reduce motion switch in Settings, coins in UI gold and dust in wax, particles keep V6's 0.05 and feel is judged by play (designer picks 1a 2a 3a 4a 5a); amended 2026-11-30 (designer): row 5's truck also bobs up and down while it drives off to sell, with puffs of exhaust smoke (wax, like the dust)
description: A juice pass of particles and small animations across the harvest loop, as config presets within the 60 FPS web budget, with a reduce-motion switch and no effect on gameplay timing
---
# Juice pass: particles and animations
**Sources:** `GDD.md` (§1 Primary Game Loop & Phase Structure; §2 Phase 1 Uncapping & Extraction Minigame; §3 Tree B and Tree C First slice; §5 Leaderboards; §6 Currencies & Offline Earnings; §7 Welcome screen and first-time hint; §8 Accessibility; §9 UI & Screens; Aesthetic & Tone; Engine Integration; Technical Constraints; Glossary), `STYLE_GUIDE.md` (the look, Palette V1, Visual rules V1–V15, Out of scope), `UI_DESIGN.md` (rules 2, 3, 4, 11), `game/PATTERNS.md` (Type Object, Update Method, Object Pool, Event Queue, Command), `game/specs/0.3.3-playtest-fixes.md` (items 13, 16, 17, 19, 23), `game/project.godot` (renderer: `gl_compatibility` on desktop and mobile).
**Trigger:** the designer, 2026-11-30, passing on the course instructor's feedback on the 0.3.2 build: "particle effects, and more animations". The particle pops on uncapping (§2 Stage 1) and the honey streams on the glass (§2 Stage 2) are already in the GDD. Every spec so far left particles, streams and haptics out as colorbox scope, so none are built. Hard constraint: 60 FPS on web and mobile (Technical Constraints; 0.3.3 item 17).

---

## 1. Concept

A **juice pass** adds short, calm feedback to the moments the player causes: a small burst, squash or flight when something changes state. It never adds a gameplay step and never makes a step take longer.

Ground rules that hold for every option:
- **Cosmetic only, zero gameplay time.** Effects run alongside state changes and never hold them up. A jar's landing squash does not delay the next jar, and the money count-up does not delay the money. A replay of the same input, with juice on and with juice off, ends in the same game state at the same game time. This keeps every harvest step's length unchanged, so run times, the rush gap and leaderboards don't move (section 3, Interactions).
- **Calm, honey first.** No screen shake, no flashing, no full-screen bursts. In a harvest view only honey-role particles glow (V2), and nothing outshines the honey (V8).
- **Colorbox-legal.** Particles are primitive meshes (`SphereMesh`, `BoxMesh`, `PrismMesh`, `PlaneMesh`) in existing palette materials, with no textures (V4). They are drawn opaque where possible: transparent particles cost overdraw and sorting on WebGL2.
- **Scaled by delta.** Every effect follows `Engine.time_scale` (the test runner's `--time-scale 6`) and game time (Update Method).

### Options

| | Option | How it works | For | Against |
|---|---|---|---|---|
| A | **Particle nodes per moment** | Bob puts a `CPUParticles3D` (or `GPUParticles3D`) node in each scene that needs one; Patricia triggers it from the script beside it. | Fastest first effect; the engine's own tool. | Each new moment is new scene and code wiring. Tuning is spread across scenes, outside the config and the Dev panel. Live particles have no shared cap. |
| B | **Animation only, no particles** | Tweens only: squash and stretch, scale pops, arcs, count-ups, sways. Reuses the tween patterns already in `cell_flight.gd`, `jar_flight.gd`, `lid_motion.gd` and `patch_slots.gd`. | Cheapest on the web. Deterministic, so snapshot tests stay stable. No particle cost to profile. | Misses half of the feedback ("particle effects"), and the two particle moments the GDD names (§2) stay unbuilt. |
| C (**recommended**) | **Juice presets as data, one player component** | Each effect is a **juice preset**, a Resource in the config (Type Object): kind (burst, stream, tween), primitive mesh, palette material, count, lifetime, spread, gravity, scale curve. One component plays a preset at a point (bursts use a few shared, pooled `CPUParticles3D` emitters; tweens act on the target node). Adding a moment means adding one preset plus one call from the emitting script's signal (Observer). One global live-particle cap and one master switch cover all effects. | A new effect is a data edit with Dev-panel live values. Reduce motion, the cap and per-view culling live in one place. Bursts that repeat (Auto-Sell, a Long Fork sweep) merge through one queue (Event Queue). | Patricia builds one small component first (about one goal step). It needs no new autoload: a child node of `main`, per the Singleton warning in `PATTERNS.md`. |

**Recommendation: C.** It is the only option where "more juice later" stays a config edit for a solo developer. It also meets the "every tunable in config, live in Dev" rule and gives Quinn one switch to turn juice off for deterministic shots.

**Renderer note, to be checked by Quinn's profile, not assumed:** the project uses the Compatibility renderer (`gl_compatibility`), and web builds run on WebGL2. I am not sure how well `GPUParticles3D` is supported on Compatibility and WebGL2 in the Godot version in use. `CPUParticles3D` is the safer default for small counts. Each emitter should be about one draw call, with its cost on the CPU (single-threaded on the web). Quinn confirms both in the item 17 web profile before the counts are set.

**Pattern notes.** Presets are Type Object data, not subclasses. The pooled burst emitters follow the Object Pool section, with the pool size in config. Juice never progresses while the player is away. When offline earnings or a skipped wait land, the game plays **one** summary effect (one computed step, as in Update Method), never a replay of each missed sale or jar. Particle randomness is cosmetic and never feeds gameplay, so it does not need `GameRng`. Quinn's shots and replays run with juice off, or with motion reduced, so they stay deterministic (Command).

## 2. Rules (gating, earning, loss, reset)

- **Always on, never earned.** Juice is not a reward and has no upgrade or unlock, with one exception: effects that follow an upgrade's look (item 19's wider spigot gives a wider pour stream) read that upgrade's level.
- **Reduce motion** (recommended, Decision 2): a Settings switch. With it on, particle bursts, idle sway and bob, and the confetti are off. State cues that carry information stay, in shortened form: the cell still changes look, the bar still fills, the icon still appears. It must never change a timing, so players with reduced motion are neither faster nor slower.
- **Master switch** (`JUICE_ENABLED`, Dev and test only): turns every effect off, for tests, shots and FPS comparisons.
- **Culling:** an emitter whose target is off-screen does not play. Continuous effects (the spin stream, idle life) stop when their view is not shown, for example the spin stream while the motor spins unattended in Phase 2 with the camera elsewhere.
- **Cap:** past `JUICE_MAX_LIVE_PARTICLES`, new bursts shrink their count; they are never queued for later.
- **Reset:** nothing to reset. Juice holds no state across sessions, runs or worlds.

## 3. Interactions

### Candidate moments across the loop

Cost: **P** = live particles at peak; **E** = emitters. "Tween" means no particles: it costs CPU per frame only while it plays.

| # | Moment | Kind | Colorbox look (primitives, palette tokens) | STYLE_GUIDE rules | Rough cost (web / Compatibility) | Effect on other systems |
|---|---|---|---|---|---|---|
| 1 | **Uncapping pop** (GDD §2 Stage 1) | Particle + tween | Each scraped cell gives a small cell scale-pop, plus 3–5 wax flakes (small hex `PrismMesh` or `BoxMesh`, **wax** token, not emissive) and 1–2 droplets (`SphereMesh`, **honey** token, may glow) that fall a short way. | V1, V2 (only the droplets glow), V6 (flake size ≥ 0.05, Decision 4), V8, V14 (flakes never hide cells) | 1 pooled E. P = flakes × cells per drag; a Long Fork sweep (whole frame) needs `UNCAP_BURST_CAP_PER_SWEEP` | Honeycomb tests count cell states, not nodes, so particles must not be children of the cell grid. Item 15's footprint is unaffected. Pairs with the popping sound and with haptics (deferred). Reduce motion: scale-pop only. |
| 2 | **Cells flying into the bucket** (exists: `cell_flight.gd`) | Tween | Add squash on launch and a small honey splash of 2–3 droplets when the cell lands in the bucket. | V2, V8, V15 (splash visible through the glass) | Tween plus a tiny burst | Tests that wait for a flight to land: the flight's duration must stay the same. Pile loading (§2) uses the same splash. |
| 3 | **Centrifuge spin: honey streams on the glass** (GDD §2 Stage 2) | Particle (continuous) + tween | Droplets (`SphereMesh`, **honey**) thrown tangentially from the comb to the inner glass wall, sliding down. The rate follows spin speed, so holding ramps it up. Slight bucket wobble. | V2, V8, V15 (the stream must read through glass; transparent sorting), V7 | 1 E while CRANKING; P = rate × lifetime. Glass transparency adds sorting cost: Quinn checks. | Crank-hold and tap tests read spin speed, not the stream. In Phase 2 the motor spins with nobody watching, so the stream is culled when not in view. Reduce motion: no stream, honey level only. |
| 4 | **Bottling: pour stream, lid, jar landing** (exists: `jar_fill.gd`, `jar_flight.gd`) | Tween (+ optional drip) | A pour stream from the spigot (thin `CylinderMesh`, **honey**) that stretches down and snaps up. Lid pop: scale overshoot. On landing, the jar squashes onto the truck bed or into the crate. | V2, V6 (stream radius ≥ 0.05), V8, V15 | Tweens; ≤ 1 small E for the drip | `jar_flight` arrival timings unchanged. Item 19: stream radius follows the spigot's width. Ground jars (from 0.4) use the same landing. |
| 5 | **Truck sale and coins** | Tween + UI particles | The truck squashes and bounces on leaving, with 3–4 dust puffs at the tyres (`SphereMesh`; colour: Decision 3). Coins: 5–8 **2D UI** coin icons (**gold** / **gold dark** UI tokens) fly from the Sell icon to the money label, and the label counts up. | V1 (no 3D coin token exists), V3 (no new accent), V10/V12 (the count-up stays legible) | UI Control tweens: cheap. A dust E of ≤ 4 P | **The money value updates at once; only the label animates.** Tests that read the label text should read Economy instead, or wait for `MONEY_COUNTUP_SECONDS`. Auto-Sell repeats merge into one flight (Event Queue). `SummaryModal` draws over the coins (item 23). |
| 6 | **Buying an upgrade** | Tween (+ small burst) | Buy button press squash; the row's level label pops. On the farm, the upgraded prop does a scale bounce with a small poof of **wax** flakes (spigot widens, gears appear, truck decals). | V3, V7, V13 (the sheet covers the farm: the bounce plays when the sheet closes, or behind the dimmed farm) | Tweens; ≤ 1 burst | Item 19's per-level looks; the icon recipe (`model_snap.py`) must shoot with juice off. Dev panel level edits trigger it too (harmless). |
| 7 | **Habitat bar filling** | Tween | The bar tweens to its new value; the blossom icon bounces. Item 16's honey pulse is reused, not duplicated. | V9 (the bar's number or length carries the value, not colour), V10 | Tween | Hint walk: item 16's `hint_habitat` glow already pulses; no second pulse while it shows. Tests read Health from Economy, not the bar's width mid-tween. |
| 8 | **Patch planting** (grow-in exists: `patch_slots.gd`, `patch_grow_seconds`) | Particle | Add a puff of 5–8 petals (small `PlaneMesh` or `PrismMesh`, **pink / lilac / buttercup** Blossom tokens) when the patch grows. | V1 (Blossom role "flowers": petals count as part of the flower; the critic confirms), V7 | 1 burst; ≤ 8 P | Toast timing unchanged. The skip icon and Dev plant also trigger it. |
| 9 | **Victory: bumble bee visitor** | Particle + tween | The visitor flies in with a loop and a bob. Petal confetti (Blossom tokens) drifts over the meadow before the victory screen; nothing glows. | V2, V3, V7, V8 (no harvest view, but honey stays the hero) | One burst of ≤ `VICTORY_CONFETTI_COUNT` P | The victory gate (`main.gd`: farm view only, no panel open) is unchanged. Confetti must not block or delay the overlay; victory-timing tests unchanged. |
| 10 | **Idle farm life** (bees, flowers, hive) | Shader / tween | Flowers sway (vertex offset in the shared flower material's shader, not per-node tweens); bees bob in their `MultiMesh` instance data; the full hive breathes gently (scale 1.0–1.02). | V4 (shaders allowed; no textures), V7 | Shader sway costs almost nothing on the CPU. Bee bob adds per-instance work each frame, on top of `bees.gd`, so it is a **frame-rate risk** until item 17 reports. | Battery on mobile (Update Method: turn processing off when idle). Reduce motion: off. Shot determinism: off in shots. |
| 11 | **UI buttons and panels** | Tween | Press squash (scale ~0.95), sheets slide up over the dimmed farm (UI_DESIGN rule 11), toasts slide in. | V11 (**the touch rect never shrinks**: scale the drawn part only), V12, V13 (overlap tests sample mid-tween) | Tween | Tests that tap right after a sheet opens: the sheet must take input from its first frame, or tests wait `SHEET_SLIDE_SECONDS`. Item 23's draw order holds throughout the slide. |
| 12 | **Floating icons appear and bob** (Harvest, Spin, Sell, item 13's fork) | Tween | Pop-in with overshoot; a slow bob of a few px; the full Harvest circle keeps its existing pulse. | V11, V13 (icons step aside by drawn circle: the bob must not make circles meet and unmeet each frame) | Tween | The hint bubble's tail is anchored on icons, so it must follow the bob or anchor to the rest position. Item 13's fork-return tween is unchanged. |
| 13 | **Haptics** (GDD §2, §8; not a particle) | Device | A short tick per uncap, a soft bump on jar landing and on sale. | none | none | GDD §8 already wants a Vibration toggle. **For checking (Quinn or Patricia):** whether `Input.vibrate_handheld()` does anything in a mobile browser, and on iOS at all. Needs a phone build to judge. |
| 14 | **Pests and wild nectar drops** (§1) | Particle | Not built yet. | — | — | Deferred with the feature. |

### Other systems

- **Rush gap and opt-in leaderboards:** unchanged by design. Run time (Glossary) is wall-clock time to the Crystal. Because juice adds zero gameplay time and reduce motion changes no timing, neither route and no booster set gains or loses. If any later effect *does* gate a step (for example, the truck waits for its bounce), it lengthens Phase 1 for both routes. That moves the fixed setup time, so Terry must re-check it. The rule above forbids it.
- **Offline earnings and Royal Jelly time skips:** one summary effect on return (the money count-up from the old to the new value), computed in one step. No replay.
- **Tests and Dev mode:** Quinn's shots (`ui_shots.py`, vote shots, the `model_snap.py` icon recipes) run with `--set juice_enabled=false`, so particle randomness never changes a picture. A suggested invariant for Quinn: the same replay with juice on and off ends in the same Economy state. Dev panel: every preset's count, lifetime and size live, plus a live-particle counter beside the FPS readout.
- **Hint walk:** bubbles anchor to rest positions, not bobbing ones. Item 16's habitat glow is the only pulse on the bar while it shows.
- **Accessibility (GDD §8):** there is no reduce-motion option in the GDD today, so adding one is a GDD change (Decision 2). Information never relies on motion alone, as V9 already requires for colour.
- **Frame rate (item 17):** juice is added after Quinn's web profile names what already costs frames. Each first-cut item carries a before/after FPS in its test report.
- **French:** the money count-up uses the house price format ("%d $").

### Recommended first cut (ranked by payoff in a short play session)

| Rank | Item (table #) | Why |
|---|---|---|
| 1 | Uncapping pop (1) | The core tactile moment; named in GDD §2; seen in the first minute. |
| 2 | Honey streams on the glass (3) | Named in GDD §2; turns the crank into something visible. |
| 3 | Pour stream, lid pop, jar landing squash (4) | Cheap tweens on a moment the player watches; ties in item 19's spigot. |
| 4 | Sale: coin flight, money count-up, truck bounce (5) | The reward beat of the loop; 2D UI, so cheap and palette-safe. |
| 5 | UI press squash, icon pop-in, sheet slide (11, 12) | Every tap feels answered; costs almost nothing. |
| 6 | Patch petal puff and Habitat bar tween (8, 7) | The 0.3 goal track; grow-in already exists, so only the puff and tween are new. |
| 7 | Victory confetti and visitor flourish (9) | The session's ending; one burst. |
| 8 | Flower sway shader (10, flowers only) | **Only if** item 17's profile leaves headroom. |

**Deferred:** bee bob and hive breathing (wait for the item 17 profile and the bee visual cap, Technical Constraints); haptics (needs a phone build, Decision 1); upgrade-prop poof (6) beyond item 19's looks; the cell flight splash (2), unless it fits for free beside rank 1; pests and nectar drops (14); textured or soft particles (art phase); screen shake (left out for calm).

### Impact table

| System | Effect | Risk |
|---|---|---|
| Harvest minigame (§2) | Builds the GDD's particle pops and honey streams; adds tweens to bottling. | A Long Fork sweep floods particles: needs the per-sweep cap. |
| Frame rate (Technical Constraints, item 17) | Adds emitters and tweens. | **High until profiled:** web is single-threaded CPU, and glass transparency adds sorting. Mitigation: cap, culling, CPU particles, after item 17. |
| Run time, rush gap, leaderboards (§5, Glossary) | None (zero-gameplay-time rule). | Low, as long as no effect ever gates a step. |
| Offline earnings (§6) | One summary count-up. | Low. |
| Tests (Quinn) | Shots need juice off; label-reading tests read Economy or wait for the count-up. | Medium: flaky snapshots and timing waits if the switch is missed. |
| Hint walk (§7, items 16, 24) | Anchors on rest positions. | Low to medium: a bobbing tail could jitter. |
| Accessibility (§8) | A new reduce-motion switch (if accepted). | Low; it is a GDD addition. |
| Palette and style (V1–V15) | Particles use existing tokens; no coin or dust token exists. | Medium: coin and dust colours, particle size vs V6, glow vs V2 (Decisions 3, 4). |
| UI (§9, UI_DESIGN) | Press squash, pop-ins and sheet slides (rule 11). | Low: touch rects must stay ≥ 120 px (V11). |
| Code size | One component plus presets in config. | Low: no new autoload, no new models. |

## 4. Parameters for Terry (and config)

These are feel values more than balance values. Terry or the designer sets them; Patricia adds each as a lower-case config key with the same name (e.g. `uncap_flake_count`), live in the Dev panel. **No final numbers.** Placeholders should err subtle (fewer, smaller, shorter); the designer confirms at play-test.

**Global**
1. `JUICE_ENABLED`: master switch for every effect (Dev and tests).
2. `REDUCE_MOTION`: the Settings switch (if Decision 2 accepts it); which effects it turns off follows section 2.
3. `JUICE_MAX_LIVE_PARTICLES`: global cap on live particles; past it, bursts shrink.
4. `JUICE_POOL_SIZE`: number of pooled burst emitters (Object Pool).
5. `JUICE_CULL_OFFSCREEN`: whether off-screen emitters skip playing.
6. `JUICE_PARTICLE_MIN_SIZE`: the smallest particle size (ties to V6, Decision 4).

**Uncapping (1)**
7. `UNCAP_FLAKE_COUNT`: wax flakes per scraped cell.
8. `UNCAP_DROPLET_COUNT`: honey droplets per scraped cell.
9. `UNCAP_PARTICLE_LIFETIME`: how long flakes and droplets live.
10. `UNCAP_PARTICLE_SPREAD`: how far they scatter.
11. `UNCAP_BURST_CAP_PER_SWEEP`: the most particles one drag or Long Fork sweep can spawn.
12. `CELL_POP_SCALE`, `CELL_POP_SECONDS`: the size and length of a cell's scale-pop.

**Centrifuge (3)**
13. `SPIN_STREAM_RATE_MAX`: droplets per second at full spin (scaled down with spin speed).
14. `SPIN_STREAM_LIFETIME`: how long a droplet slides on the glass.
15. `SPIN_BUCKET_WOBBLE`: the bucket's wobble amount while spinning.

**Bottling (4)**
16. `POUR_STREAM_RADIUS`: the pour stream's thickness (follows `spigot_widen_per_level`).
17. `LID_POP_SECONDS`, `LID_POP_SCALE`: the lid's overshoot.
18. `JAR_LAND_SQUASH`, `JAR_LAND_SECONDS`: the jar's landing squash.

**Sale (5)**
19. `SALE_COIN_COUNT`: coins per sale flight (merged for Auto-Sell bursts).
20. `SALE_COIN_FLY_SECONDS`: how long a coin takes to reach the money label.
21. `MONEY_COUNTUP_SECONDS`: the label count-up length (the value itself updates at once).
22. `TRUCK_DEPART_BOUNCE`, `TRUCK_DUST_COUNT`: the truck's bounce on leaving and its dust puffs.

**Habitat, patches, victory (7, 8, 9)**
23. `HABITAT_BAR_TWEEN_SECONDS`: the bar's fill tween.
24. `PATCH_PETAL_COUNT`: petals per planted patch (the existing `patch_grow_seconds` stays).
25. `VICTORY_CONFETTI_COUNT`, `VICTORY_CONFETTI_SECONDS`: the victory confetti's size and length.

**UI (11, 12)**
26. `BUTTON_PRESS_SCALE`, `BUTTON_PRESS_SECONDS`: the press squash (drawn part only).
27. `ICON_POP_IN_SECONDS`: a floating icon's pop-in.
28. `ICON_BOB_AMPLITUDE_PX`, `ICON_BOB_SECONDS`: the floating icons' bob.
29. `SHEET_SLIDE_SECONDS`: the sheet slide-up.

**Idle (10, conditional)**
30. `FLOWER_SWAY_AMPLITUDE`, `FLOWER_SWAY_SPEED`: the flower sway.
31. `BEE_BOB_AMPLITUDE` (deferred): the bees' bob.

**Haptics (13, deferred)**
32. `HAPTIC_UNCAP_MS`, `HAPTIC_JAR_MS`, `HAPTIC_SALE_MS`: vibration lengths.

The run-time parameters (`RUSH_GAP_TARGET`, `CAP_*`) need no change: the zero-gameplay-time rule keeps juice out of them.

## Decisions needed from the designer
Nothing here is final until the designer picks. Counts wait for Quinn's item 17 web profile.

1. **Scope and timing of the first cut.** (a) The 7–8 ranked items, built after the item 17 frame-rate fixes (recommended). (b) Only the two GDD-named effects (uncapping pop, honey streams) now, the rest later. (c) The whole table, haptics included.
2. **Reduce motion.** (a) Add a "Reduce motion" switch to Settings (a GDD §8 addition) that turns off particles, idle motion and confetti but keeps information cues (recommended). (b) Follow the device or browser setting only, with no switch (whether Godot can read that setting on web and mobile needs checking). (c) No switch; keep every effect subtle.
3. **Coin and dust colours** (no palette token exists for either). (a) Coins as 2D UI icons in the existing **gold** and **gold dark** UI tokens, dust in **wax** (recommended: no new token). (b) The designer adds new tokens (a 3D coin gold, a dust tone), which count against V3's accent limit. (c) No coins: small jar or honey-drop icons fly to the money label instead.
4. **Particle size vs V6** (nothing thinner than 0.05 units). (a) Particles are at least 0.05: chunkier, more low-poly, no guide change (recommended). (b) The designer exempts short-lived particles from V6, as rims and handles are exempt.
5. **Motion rules in the style guide.** STYLE_GUIDE leaves "animation feel" out of scope. (a) Keep it so: feel is judged by the designer playing, plus Quinn's FPS numbers (recommended for now). (b) Add a few motion rules (no shake, no flashing, max live particles, honey-only glow in bursts) that Vera checks on shots taken with juice on.
