---
author: orchestrator
type: outline
status: draft
description: Open questions for a Dev panel revamp, before any spec; the designer's own words come first, so this lists no spec items
---

# Outline: Dev panel revamp (questions only)

This is not a plan and not a spec. The Dev panel is game code (`game/scripts/dev_panel.gd`), so a revamp becomes a spec in `game/specs/` built by `goal_agent.py`. It gets spec items only after the designer has answered these questions in their own words ([[source-before-spec-item]]).

## What the designer has said

- **2026-11-04** ([[dev-mode-and-pacing]]): every tunable lives in the config, every spec includes a Dev mode, and values are tuned by feel during play.
- **2026-12-08** (relayed by the main session): "at least setting any upgrade's level live".

That is everything on file. Nothing else below is a decision.

## What the panel is today (facts, for the questions)

- `game/scripts/dev_panel.gd` has 541 lines.
  - It opens with the backtick key or a three-finger tap (`:8-9`).
  - It is one column (`_build`, `:281-325`): title, FPS/particles, phase, an actions row, a file row, the recording label, then one scroll list. That list holds a Sounds section, then one row per config value: every exported `GameConfig` property, via `GameConfig.value_names` (`game_config.gd:361`), about 180 rows in one flat list with no groups.
- The actions row (`:380-422`) has:
  - Fill hive, +$100, Truck home and Reset progress;
  - Replay hint, Show welcome and Show victory;
  - +1 patch (free), Health to thriving − 1 patch, Reset habitat and Unlock Journal;
  - the Bottom slot toggle, Show UI bounds, Language EN/FR, and seven speed buttons.
- **Upgrade levels:** `Economy.set_level(id, lv)` (`economy.gd:154`) already sets any upgrade's level, clamped to its max, with the same signals as a buy. Its comment says "buy() and Dev mode use it". Today only "+1 patch (free)" calls it (`dev_panel.gd:445-446`). The eight ids are in `economy.gd:61`: swarm, flight, heated_fork, gearing, spigot_flow, faster_delivery, auto_sell and plant_patch.
- **Save:** `save_values()` (`:120`) writes only the values that differ from the defaults to `user://dev_config.json` (L22: a full snapshot once hid new defaults). Levels and money are progress, not config, so they are not in that file.

## Open questions

### Scope
1. Is "set any upgrade's level live" the whole revamp for now, or the first item of a larger one ("at least")? If larger, which other annoyances from play-tests should it cover?
2. Is this its own spec (e.g. 0.4.x "Dev panel"), or items inside the next feature spec?

### Upgrade levels
3. Which control per upgrade: a −/+ stepper, a slider 0..max, a number field, or a "max" button? Should it also go down (taking levels away), or only up?
4. Should a level set in Dev cost money, refund money, or leave money alone?
5. Should every level's knock-on effects run as if bought? For example: Auto-Sell level 1 moves the phase to 2 (`economy.gd:166-168`), Swarm adds bees, and plant_patch grows a patch and Health. Or should the number change silently?
6. Should Dev-set levels persist like progress (in the save), or reset at the next start like the speed buttons?
7. Should the Shop and quick-buy rows update at once to show the new level and next cost (they listen to `upgrade_changed`)?

### Layout and finding things
8. The value list is about 180 flat rows. Do you want them grouped (by system: hive, harvest, centrifuge, truck, shop, audio, juice...), searchable, or pinned favourites?
9. Should the panel stay full-screen over the game, or become a side or bottom sheet so you can watch the farm while you tune?
10. Should the panel follow `UI_DESIGN.md` (icons, the honey palette), or stay a plain debug panel? Today it is plain Godot controls.

### Presets and sharing
11. Do you want named presets ("late game", "first harvest", "all upgrades max") that set levels, money and phase in one tap?
12. Should a set of tuned values be exportable as text you paste into a decision or a balance proposal for Terry (today: `print_values()` to the console)?

### Safety
13. Should Dev mode stay in the itch/web build, hidden behind the three-finger tap, or be stripped from release builds?
14. Any value that must NOT be live-editable (because it only applies at start and editing it mid-run would mislead)?

## Next step

Ask these in AskUserQuestion: questions 1, 3, 4, 5 and 6 first, since they decide the upgrade-level item. Then write the spec from the answers in the designer's words, with its Dev-mode and test lines as every spec has.
