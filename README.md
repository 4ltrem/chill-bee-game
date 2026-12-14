# chill-bee-game

Multi-Agent AI for Game Development Assignment repo.

**Chill Bee Game** is a cozy, mobile-first beekeeping idle game. You start by harvesting honey by hand, automate the farm step by step, and then reset it for permanent bonuses. A share of the game's revenue funds real-world bee conservation. The working titles are *Digibees*, *My Bee Hotel* and *Pocket Hive*.

Play it! >>> https://4ltrem.itch.io/chill-bee-game <<<

The full design is in [GDD.md](GDD.md). The document is a **first draft**: the systems are mostly defined, but most of the numbers are not yet (see [Outstanding TBDs](#outstanding-tbds)).

---

## Game Overview

### Pitch
The game is a cross between *Egg, Inc.* and *Factorio*. The player discovers a tiny magical pocket world that needs a beekeeper to restore it. You pan and zoom around a low-poly diorama farm as it grows, and upgrade three things: the bees, the hive and tools, and the native habitat. The habitat tree is measured in biodiversity rather than honey: native wild bees pollinate, boost production, and fill a Bee Journal, while too many managed hives without enough habitat lowers Habitat Health.

### Core Loop
**Bees forage → hive fills → uncap & extract → sell honey → reinvest**

| Phase | What the player does |
|---|---|
| **1. Manual** | Harvest by hand in a tactile three-stage minigame: swipe to uncap the comb, spin the centrifuge, then bottle the honey and send the truck to sell it. A small free overflow buffer keeps production going while the hive is full. |
| **2. Automation** | Buy automation upgrades (the centrifuge motor, the auto-scraper, a truck that sells by itself) to take over the manual work. |
| **Expansion** | Buy land and place hive and flower units on each biome's grid. Biomes can grow indefinitely, and higher-tier units cost more but fit more honey production into less space. |
| **3. Optimization** | Build the capstone Royal Honey Refinery and charge it with honey from every biome to earn a **Royal Crystal**. Then optionally reset: the swarm splits and leaves to restore a new pocket world. Crystals carry over, and each one gives a stacking production boost plus one starting upgrade for future runs. |

Within a run, the player moves through four biomes in order: Sunny Meadow → Alpine Valley → Enchanted Grove → Cloud Gardens. Reaching a biome's Habitat Synergy threshold (enough flowers for its bees) unlocks the next one, and earlier biomes keep producing. The capstone is normally reached in the last biome, but can be speedrun from the first. Each finished world is kept as its own save that can be loaded and played.

### Currencies
- **In-game money:** earned by selling honey; spent on land, units, upgrades and research; resets each run.
- **Royal Jelly (premium):** earned slowly through play and ads, or bought; spent on time skips; kept across resets.
- **Royal Crystal (prestige):** earned by charging the Refinery; each gives +15% production (additive) and one starting upgrade; account-wide.

### Leaderboards (post-launch, opt-in)
The game is cozy by default; players who want to compete opt into speed-run boards. These boards measure wall-clock time from the start of a run until the Royal Crystal forms, validated on the server. Players only race others with the same set of paid boosters and a similar Royal Crystal count. Watching free rewarded ads keeps a player on the unboosted board, but spending Royal Jelly on time skips puts the run in its own bracket.

### Real-World Impact
A fixed percentage of each revenue stream funds bee conservation (native bee habitat and managed hives), starting with Canadian partners. The revenue streams are rewarded ads, the Impact Pass and the Patron Pass.

### Audience & Scope
- **Audience:** adults and teens who play cozy games, with family-friendly content. An age gate turns on a kid mode for under-13s: no personalized ads, a parental gate on purchases, and no public username.
- **Team:** a solo developer directing AI agents in Claude Code. The agent roles are in [_meta/team.md](_meta/team.md).
- **Engine:** Godot (GDScript). Art comes from purchased low-poly asset packs.
- **Launch platforms:** iOS and Android, in English and French.
- **Timeline:** milestone-based, with no fixed launch date. The course builds have dates up to 0.3.0 (2026-11-29) in [MILESTONES.md](MILESTONES.md); the first playable is one full rough run in Sunny Meadow.
- **Launch scope:** Sunny Meadow and Alpine Valley, rewarded ads and the Impact Pass, local personal-best times.
- **Post-launch:** biomes 3–4, the Patron Pass, online leaderboards, the live Impact Dashboard, and possibly Switch and PC/Mac.

---

## Repository Contents

| Path | Contents |
|---|---|
| [AGENTS.md](AGENTS.md) | Entry file for AI agents: where everything lives and where to go for each task. |
| [CONTEXT.md](CONTEXT.md) | The design loop: request, proposal, decision, apply. |
| [GDD.md](GDD.md) | Game design document |
| [MILESTONES.md](MILESTONES.md) | Build stages, version numbers (`0.<milestone>.<build>`) and the milestones with their course deliverables |
| [STYLE_GUIDE.md](STYLE_GUIDE.md) | The approved look and voice rules (V1–V15, T1–T6) and palette tokens that scenes and text are checked against. |
| [STYLE_LOOP.md](STYLE_LOOP.md) | How the two style loops (visual: Bob, `style_check.py`, Vera; voice: William, Clara) enforce the guide, with the demo runs and their cost. |
| [UI_DESIGN.md](UI_DESIGN.md) | The designer's UI preferences and the UI canvas map; read before any UI work. |
| [TASTE.md](TASTE.md) | The designer's taste profile mined from past picks: trust levels, tie-breaks and rules for design calls made with no designer present, plus the calibration log format. |
| [GOAL_AGENT.md](GOAL_AGENT.md) | The goal agent (`_tools/goal_agent.py`) that builds a milestone spec goal by goal, with the 0.1.4 run and its cost. |
| [PIPELINE.md](PIPELINE.md) | The complete AI dev pipeline (Assignment 7): the playable link and 2-minute steps, the automated flow, and the one-page audit; the full audit is `_meta/drafts/a7/audit.pdf`. |
| [ONBOARDING.md](ONBOARDING.md) | A draft onboarding guide for working in this repository (unfinished). |
| [gdd-review/reviews/](gdd-review/reviews/) | A multi-agent design review of the first draft. Six reviewer agents each reviewed it independently, then cross-examined each other, and a moderator wrote a synthesis ([SYNTHESIS.md](gdd-review/reviews/SYNTHESIS.md)). It was run with [gdd-review-kit](https://github.com/GixGosu/gdd-review-kit). |
| [gdd-review/gdd.txt](gdd-review/gdd.txt) | Snapshot of the GDD as it was reviewed. Many review findings have since been addressed in `GDD.md`. |
| [proposals/design/](proposals/design/) | Feature design proposals, e.g. the capstone [Royal Honey Refinery](proposals/design/capstone-machine.md) (Gerard). |
| [proposals/balance/](proposals/balance/) | Balance reports, e.g. [Royal Crystal balance](proposals/balance/royal-crystal-balance.md) (Terry). |
| [CREW.md](CREW.md) | The content crew: three agents (Ruth, William, Clara) and the orchestrator that produce the game's player text, with a diagram and results. |
| [content/](content/) | Story outlines and Bee Journal text in English and French (William). |
| [research/](research/) | Checked sources (Ruth): each claim with a verbatim quote, URL and date, for William and Connie. |
| [audio/](audio/) | Licence-checked sound and music shortlists (Andrew). |
| [game/](game/) | The Godot project: scripts (Patricia), scenes (Bob), tests and reports (Quinn); `game/reports/` holds builds, goal runs, style runs, votes and variants. |
| [_tools/](_tools/CONTEXT.md) | The workspace scripts: checks, the content, style and goal loops, vote pages, Godot test and build runners, usage hooks, end-of-day helpers. |
| [operator/](operator/CONTEXT.md) | The operator's contract (Oscar, a Sonnet main session that routes the day's work), the stops it hands off and the job queue (retired 2026-11-23; kept as history). |
| [_templates/](_templates/) | Blank starters for proposals, content, research briefs, audio lists, run blackboards, decision logs, learnings and new agents. |
| [_meta/learnings/](_meta/learnings/CONTEXT.md) | One record per break: how it was noticed, its cause, fix and the check that now prevents it ([index](_meta/learnings/_index.md)). |
| [_meta/](_meta/) | Workspace records: the roster, run log, learnings, project memories (`memory/`) and each session's decision log (`sessions/`). |
| [_meta/team.md](_meta/team.md) | The agent roster, each agent's model, and the rules they follow; each has a definition in `.claude/agents/`. |
| [_meta/agent-runs.md](_meta/agent-runs.md) | Token, tool-call and duration summary of every agent run; the rows are in `agent-runs.csv`. |
| [.claude/agents/](.claude/agents/) | Runnable Claude Code agent definitions, one per role in the roster. |
| [gdd-review-v2/](gdd-review-v2/) | Second review, of the GDD at commit `8ddb97a` after the first round of fixes and peer feedback. Its [SYNTHESIS.md](gdd-review-v2/reviews/SYNTHESIS.md) compares the results with the first review. |

---

## Special Thanks and Contributors

* **Jemmy Lafontaine**: music. The game's backing track (`game/assets/audio/music/`) is Jemmy's work, credited in the game's Settings screen next to the music controls.
* **Sound effects**: CC0 sounds from [OpenGameArt.org](https://opengameart.org/) contributors, including Luckius (menu open sound). Each sound's source page and licence are listed in the shortlists in [audio/](audio/) (e.g. [audio/sfx-playtest-12-6.md](audio/sfx-playtest-12-6.md)).

---

## Outstanding TBDs

### Economy & Numbers
- [x] Income side of the economy: base jar price, bee fill rate, harvest cycle time: provisional, spigot-income-balance
- [ ] Habitat Health values (multipliers, costs, levels) and how much hive count lowers it
- [ ] Honey sale value for each biome
- [x] Automation upgrade costs (motor, auto-scraper, Faster Delivery): provisional, first-automation-values
- [x] Spigot Flow (more jars at once): levels and costs: provisional, spigot-flow-multi-jar + spigot-flow-multi-jar-balance (jars at once 1, 2, 4, 6, max level 3, $30 x 1.30; the -14% cut retired)
- [ ] Spigot look per level: groups re-composed so each level's outlets = its jars at once (2, 4, 6); joint style r6-c picked 2026-12-08; Bob promotes it, then per-level icons reshot
- [ ] Bee Journal sources list in-game, so the entries' ⁵/⁶ markers (kept verbatim, designer 2026-11-09) point to their sources
- [x] Heated Fork "clean cut" batch bonus: dropped (designer 2026-12-03); reach is the fork's only effect
- [x] Upgrade mode UI: the Tools icon in an automated unit's zoom (designer 2026-11-23, 0.3.1 item 8)
- [ ] Build › Open for automated units (`ui-screens.md` decision 4, still unanswered)
- [x] Back button size (arrow decided 2026-11-23, 0.3.1 item 6; size confirmed by the designer 2026-12-03)
- [ ] Overflow Storage capacity and costs (free buffer is 1 extra frame)
- [ ] Land expansion costs
- [ ] Hive and flower unit tiers: costs, production and space per tier
- [ ] Research values (genetics multipliers and unit-tier unlocks)
- [x] Tool-upgrade flat bonuses after automation: provisional, first-automation-values
- [x] Auto-Sell costs (no discount: the truck leaves when full and sells at full price): provisional, first-automation-values
- [ ] Jar crate tiers: jars waiting and truck load per tier, upgrade costs (tier 1 = 10 jars, provisional; tiers 2-3 also re-price Spigot Flow levels 2-3)
- [ ] Harvest logistics: centrifuge capacity (frames), truck capacity (jars) and truck trip time
- [ ] Centrifuge Gearing gears: look revision after 0.2 ("good enough for now, will need revision later", designer on `gearing-r6-b5`, 2026-11-09)
- [ ] Wider fork upgrade: a possible later upgrade, its look the wide rake head of `fork-r1-c` (designer, Design Votes 2026-11-09)
- [x] Long Fork: unlock condition, cost, and how it leads into automated uncapping: provisional, first-automation-values
- [ ] Royal Jelly prices, time-skip costs, and Patron daily stipend amount
- [ ] Impact Pass and Patron Pass prices

### Progression
- [ ] Refinery parameters (build cost, charge target, biome affinities, Habitat Synergy minimum): Terry
- [ ] Habitat Synergy threshold for each biome
- [ ] Royal Crystal starting-upgrade whitelist
- [ ] Max levels for the starting-hives and starting-wildflower-plot Crystal options
- [ ] Native bee species: provisional effects set (Terry); Glowcap digger pollination value, real values and run length with native bees still to confirm
- [ ] Flower list for the habitat tree
- [ ] Flowering system: a bigger design discussion (designer 2026-12-08). Kept for it: the per-level patch model (`game/scenes/variants/preview-plant_patch-r2/preview-plant_patch-r2-b.tscn`, separate patch levels, fits the watering mechanic), the trowel and the sproutling (`preview-plant_patch-r1-a.tscn`), and a future sequence where a bee plants flowers brought on the truck bed with the trowel
- [ ] Bee tools: a bigger design discussion (designer 2026-12-08), tied to the flowering system above: the planting shovel/trowel, the pollen basket (a real basket, not a ball: `bee-legs-r3` read as "a gold ball"), watering, and the bee legs that hold them (reference: `game/scenes/variants/bee-legs-r1/bee-legs-r1-c.tscn`, whose thicker legs read as more detailed than the thin r2-r3 takes)
- [ ] Honey glow as a top-level mark (designer idea 2026-12-08, progression and art direction): subtle honey glow marks an upgrade's final level, mainly for researched items (e.g. a honey-drop booster on the truck); needs a STYLE_GUIDE V2 decision, since today only honey itself glows

### Leaderboards
- [ ] Royal Crystal tier ranges: move the high split down to where the rush enters the 5% window (~92 Crystals at +15%)
- [ ] Re-check the Refinery research ladder for +15% Crystals (Terry)

### Real-World Impact
- [ ] Fixed donation percentage for each revenue stream (ads, Impact Pass, Patron Pass)
- [ ] Confirmed agreements with conservation partners

### Story & Characters
- [ ] Final game title
- [ ] Guide character's name and personality

### Production
- [ ] Milestone dates after the course (0.4 and later; the course builds are dated in [MILESTONES.md](MILESTONES.md))
- [ ] Daily token budget: first calibration gives ~2.0M tokens/day (provisional; refine with a larger task, see [_meta/agent-runs.md](_meta/agent-runs.md))
- [ ] Test device models and visual bee cap
- [ ] Backend provider (managed game-backend service)
