Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C3. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (). These existing tests read names it touches:
- `tests/snapshot_pop.gd` [snapshot]: `_process` (store_string)
- `tests/test_audio.gd` [unit]: `t_settings_audio_choice_survives_reload_of_settings_json_twice` (settings_ui, t_settings_audio_choice_survives_reload_of_settings_json_twice)
- `tests/test_dev.gd` [unit]: `t_dev_save_only_edited_values` (JSON), `t_dev_user_file_ignored_when_off` (JSON, store_string)
- `tests/test_flower_sway.gd` [unit]: `t_flower_sway_amplitude_is_zero_with_reduce_motion_on_twice` (settings_ui)
- `tests/test_helpers_13.gd` [unit]: `_jc_ui` (settings_ui)
- `tests/test_music.gd` [unit]: `_mu_settings_ui` (settings_ui)
- `tests/test_replay.gd` [unit]: `t_probe_replay_without_back_stays_in_zoom` (JSON, store_string)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
3. **A stale Settings mutation fixed** (after-final list: "mutations.json 'choice is never saved' line check"). Today the mutation "0.3.4 item 7: the choice is never saved to the file" (`tests/mutations.json:3428`) looks for `f.store_string(JSON.stringify(_audio_on))`, but `settings_ui.gd` now saves with `f.store_string(JSON.stringify(data))` (:292), so the mutation can't apply. After this change its `find` matches the current save line, the `replace` still writes an empty object, and `mutate.py` reports it CAUGHT by `t_settings_audio_choice_survives_reload_of_settings_json_twice`. Quinn also lists any other mutation in `tests/mutations.json` whose `find` string no longer exists in its file and fixes it the same way. A mutation that no test catches any more goes in his report. It isn't removed.

Reply in at most 150 words: files changed, node names used, open questions.