Goal agent run `0.3.4`, fix round 2 for goal C3 of `game/specs/0.3.4-audio.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.
    ERROR: The object does not have any 'meta' values with the key 'sfx_fade'.

Spec text:
3. **One SFX player, fed by the existing signals** (`PATTERNS.md`: Observer, Type Object, Object Pool). Today no script plays a sound. After this change a new `sfx_player.gd`, a child node `SfxPlayer` of `main` (no autoload, per the Singleton warning), plays each moment by id: `SfxPlayer.play(id)`. Each moment's settings are a **sound preset** in config (`sfx_presets`, one entry per id in item 1's table): `path` (a file, or a folder of variants: every sound file in it), `volume_db`, `pitch` (1.0 for every moment; kept for tuning by ear), `pitch_jitter` (random ± each play, placeholder 0), `min_gap` (s; a second play inside it is dropped) and `loop` (true for `crank_loop` and `bee_hum`, set on the stream in code, so the `.import` files stay as imported). A folder preset plays one variant at random each time, never the same one twice in a row (item 4). One-shots use a small pool of `AudioStreamPlayer`s (`sfx_pool_size`, placeholder 8; when all are busy the oldest stops). For tests, `SfxPlayer.played` lists the ids played, in order, since the last `clear_played()`. The moments and their triggers:
   | Moment id | Plays when | Hooked on |
   |---|---|---|
   | `uncap_pop` | a cell uncaps | `honeycomb.gd` `cell_scraped` (a sweep scrapes many cells in one frame: `min_gap` 0.04 keeps it a patter, not a roar) |
   | `bucket_land` | a scraped cell lands in the bucket | the landing callback in `cell_flight.gd` `launch` (`min_gap` 0.06) |
   | `crank_loop` | the barrel spins | `centrifuge.gd`: starts when `spin_speed` > 0.01, stops when it reaches 0; the file is the one for the Gearing level (item 5) |
   | `honey_pour` | a jar fills under the spigot | the fill tween in `jar_flight.gd` `fetch`: starts with it, stops (fade) at `JarFill.set_full` |
   | `lid_pop` | a jar is bottled | `centrifuge.gd` `jar_bottled` |
   | `jar_clink` | a full jar lands on the truck bed or in the crate | the arrival callback in `jar_flight.gd` `send` (`min_gap` 0.08) |
   | `truck_start`, then `truck_drive_off` | the truck leaves to sell | `truck.gd` `departed`; the drive-off starts `sfx_drive_off_delay` s later (placeholder 1.0) |
   | `sale_coins` | a sale is made | `truck.gd` `sold` (one random drop per sale: Auto-Sell repeats inside `min_gap` 0.5 merge) |
   | `buy_upgrade` | a Buy succeeds in the Shop, Tools or the quick-buy bar | `economy.gd` `upgrade_changed`, only when the level went up from a Buy (not from the Dev panel or a load) |
   | `patch_dig`, then `patch_thump` | a wildflower patch is planted | `patch_slots.gd` `planted`: a random dig, then a random thump `sfx_thump_after_dig` s later (placeholder 0.9; cut r1: "needs a thump to signal the flower was planted") |
   | `hint_appear` | the hint bubble shows a new step | `hint.gd`, on entering ACTIVE with a new step key: each hint step has its own variant, step index modulo 6 (`play_variant(id, index)`; cut r1: "one per hint") |
   | `ui_tap` | any button is pressed | every `BaseButton` under the UI (connected as nodes enter the tree), except a Buy or quick-buy press that plays `buy_upgrade` instead |
   | `panel_open`, `panel_close` | a sheet or panel opens or closes | `modal_panel.gd` open/close (Shop, Journal, Settings, summary) |
   | `victory` | the victory overlay shows | `victory_overlay.gd` `shown` |
   Placeholder volumes: UI −12 dB, hint −14 dB, uncap and bucket −10 dB, drive-off −8 dB, the rest −6 dB, `victory` 0 dB (`bee_hum` and `meadow_bed`: item 5). The scripts emit; only `sfx_player.gd` knows the files, so a moment's file or settings change in config alone.

Reply in at most 150 words.