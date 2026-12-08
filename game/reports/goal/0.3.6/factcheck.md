---
spec: 0.3.6-after-final-polish.md
spec_hash: 62772f311187
claims: 27
untrue: 0
unclear: 2
---
# Fact-check: 0.3.6-after-final-polish.md

Written by `_tools/spec_factcheck.py` (L52). goal_agent builds only when every row is TRUE or NEW and `spec_hash` matches the spec. Fix an UNTRUE claim in the spec and re-run; settle an UNCLEAR one in the spec, or set its verdict to TRUE by hand once checked. Every claim kept its earlier verdict. 27 unchanged claims kept their earlier verdicts; 0 checked now.

| # | Verdict | Evidence | Why | Item | Claim |
|---|---|---|---|---|---|
| 1 | TRUE | `game/assets/icons/upgrades/heated_fork_1.png`, `heated_fork_5.png` | Designer 12/8, after the main session opened the icons: the ellipse centre sits 20-30 px left of the tines at 288 px. Was UNCLEAR: the code centres the ring on the tines' screen-space bounding box, which doesn't settle whether it looks a little left in the shot. | 2 | Today, in the per-level icons `heated_fork_<level>.png` (`model_snap.py --recipe upgrades`, shot with no `Honeycomb`), `uncap_fork.gd` `_place_reach_box_alone` (:113) draws the `ReachRing` a little left of the tines' centre. |
| 2 | NEW |  | It only names the item this spec adds. | 3 | 3. **A stale Settings mutation fixed** (after-final list: "mutations.json 'choice is never saved' line check"). |
| 3 | TRUE | `game/tests/mutations.json:3430`, `game/scripts/settings_ui.gd:292` | The `find` is `f.store_string(JSON.stringify(_audio_on))`, but the save line is now `JSON.stringify(data)`. | 3 | Today the mutation "0.3.4 item 7: the choice is never saved to the file" (`tests/mutations.json:3428`) looks for `f.store_string(JSON.stringify(_audio_on))`, but `settings_ui.gd` now saves with `f.store_string(JSON.stringify(data))` (:292), so the mutation can't apply. |
| 4 | NEW |  | It describes the state after the fix. | 3 | After this change its `find` matches the current save line, the `replace` still writes an empty object, and `mutate.py` reports it CAUGHT by `t_settings_audio_choice_survives_reload_of_settings_json_twice`. |
| 5 | TRUE | `game/tests/test_replay.gd:20`, `game/tests/run_tests.gd:340` | Both tests carry a "Set aside 2026-12-01" note and a `t_probe_` name, and `run_tests.gd` runs `t_probe_` tests by name only. | 4 | Today `tests/fixtures/recording_fill_and_back.json` was recorded under the old pointer rule (0.3.3 item 15 moved uncapping under the tines), so `t_probe_replay_fill_and_back` and `t_probe_replay_without_back_stays_in_zoom` (`tests/test_replay.gd:21`, :51) are set aside out of `run_tests.gd`. |
| 6 | NEW |  | It is a rule for what the spec's work does if the fix fails. | 4 | If `replay_core.gd` still can't reproduce scraping (12/4 note in the 0.3.5 spec, item 1), Quinn says why in his report and the item stops for the designer. |
| 7 | TRUE | `_tools/godot_run.py:88` | The comment records the leak (about 1 start in 3) and cites `_runs/20261203-163009`, though I did not open the run log. | 5 | Today, at `--quit-after`, the bee hum and meadow bed `.ogg` playbacks are sometimes still held by the audio thread (`_runs/20261203-163009`). |
| 8 | TRUE | `_tools/godot_run.py:96` | `audio_only_exit_leak` counts the leak as noise only when named leaks exist and all are audio. `sfx_player.gd:72` no longer stops players in `_exit_tree`, and the "2 of 6" figure and D328 I did not check. | 5 | Stopping the players in `_exit_tree` didn't help (2 of 6 still leaked), so `godot_run.py` counts a leak as noise only when every named leak is audio (D328). |
| 9 | NEW |  | It describes what Patricia will report after this change. | 5 | After this change Patricia names the cause in her report (for example, a looping `AudioStreamPlayer` still playing when the tree is freed, or a stream held by `sfx_player.gd`'s pool). |
| 10 | NEW |  | It is a commitment about future behaviour. | 5 | `godot_run.py` keeps its audio-noise rule until the designer drops it. |
| 11 | TRUE | `game/scenes/props/centrifuge.tscn:106`, `game/scripts/centrifuge.gd:306` | There is one `Spigot` mesh, and `update_spigot_width` scales x and z by `1.0 + config.spigot_widen_per_level * float(level)`. | 6 | Today `centrifuge.tscn` has one `Spigot` mesh, and `centrifuge.gd` `update_spigot_width` (:298) scales its radius by `1 + spigot_widen_per_level x level`. |
| 12 | NEW |  | It describes the new groups. | 6 | After this change Bob instances the five groups on the centrifuge at the `Spigot`'s spot, so each one's tip meets the bucket wall where the `Spigot` does today. |
| 13 | NEW |  | It describes the new look. | 6 | At level n (1-5) only that level's group shows and the `Spigot` is hidden. |
| 14 | NEW |  | It describes the new groups. | 6 | The groups keep scale 1 at every level: |
| 15 | NEW |  | It describes the retirement of the setting. | 6 | `spigot_widen_per_level` and its scaling are retired (designer, 12/8: "new look only"). |
| 16 | TRUE | `game/scripts/centrifuge.gd:860` | `_pour_stream.position` is set from `_spigot_jar.position`, so the stream sits over the jar, which is placed by `SpigotJar` in `centrifuge.tscn:110`. The "don't move" part is NEW. | 6 | The jar still fills under the spout: the `SpigotJar` spot and the honey stream (drawn above the jar, `centrifuge.gd:860`) don't move. |
| 17 | TRUE | `game/scripts/centrifuge.gd:860` | Designer 12/8: a rule for the new look, accepted. Was UNCLEAR: there is a single `_pour_stream` today, but "at levels 4 and 5" describes the new look. | 6 | At levels 4 and 5 there is still one stream; the play-test judges whether the extra nozzles need streams too. |
| 18 | TRUE | `_tools/snap_recipes.json:31` | The `spigot_flow_1..5` shots set `spigot_level_override` and call `update_spigot_width`. | 7 | 7. **Per-level Spigot Flow icons from the new look.** Today `spigot_flow_1..5.png` show the widened pipe (`_tools/snap_recipes.json`, `upgrade_levels`, calling `update_spigot_width`). |
| 19 | TRUE | `game/scripts/game_config.gd:107`, `game/scripts/truck.gd:296`, `game/scenes/props/truck.tscn:283` | Max level is 4, `groups_shown` lists those four groups, and `Level5` has `visible = false` and no code shows it. | 10 | Today `faster_delivery_max_level` is 4 (`game_config.gd:107`), `truck.gd` `groups_shown` (:294) knows `Stacks`, `DecalsSmall`, `DecalsBold` and `FlamesTop`, and the `Level5` group in `truck.tscn` is always hidden. |
| 20 | NEW |  | It says what the spec keeps for levels 0-4 after the change. | 10 | Levels 0-4 look as today (`Level5` hidden). |
| 21 | NEW |  | It states the rule the new level follows. | 10 | The trip time follows the existing rule: |
| 22 | TRUE | `game/scripts/game_config.gd:120`, `game/scripts/game_config.gd:121` | The base cost is 60.0 and the growth is 1.30, and 60 × 1.30^4 = 171.4, which floors to 171. | 10 | The shop's cost for level 5 follows the existing growth (`faster_delivery_base_cost` 60 x 1.30^4 = 171 coins), a placeholder Terry rechecks in 0.4. |
| 23 | NEW |  | It quotes the designer's request. | 11 | 11. **The Plant patch tile shows the patch number** (designer, 12/8: "keep the original flower_patch icon and show the patch number in the preview's upper-right corner"). |
| 24 | TRUE | `game/scripts/preview_tile.gd:23`, `game/scripts/shop_ui.gd:724` | The tile loads `plant_patch.png` through `icon_path`, and nothing draws a patch number. | 11 | Today the Plant patch row's `PreviewTile` shows `plant_patch.png` and no number. |
| 25 | NEW |  | It is a plan for the code to be changed. | 6 | `centrifuge.gd`, the level look replacing `update_spigot_width` (the function may keep its name for the callers at :584 and :689, or they move to the new one); |
| 26 | NEW |  | It is a planned test. | 6 | item 6: each `SpigotLevel<n>` group's tip is within 0.05 m of today's `Spigot` tip; |
| 27 | NEW |  | It is a planned change to `groups_shown`. | 10 | `groups_shown` shows `Level5` only at 5 and keeps levels 0-4 as before; |
