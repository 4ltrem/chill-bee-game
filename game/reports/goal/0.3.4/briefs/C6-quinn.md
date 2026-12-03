Goal agent run `0.3.4`, spec `game/specs/0.3.4-audio.md`, goal C6. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/farm_input.gd` [unit]: `reset_dev_config` (file_exists)
- `tests/snapshot_pop.gd` [snapshot]: `_run` (file_exists)
- `tests/test_base.gd` [unit]: `_cleanup` (file_exists), `_backup_user_cfg` (file_exists), `_restore_user_cfg` (file_exists)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (file_exists), `t_dev_save_only_edited_values` (file_exists)
- `tests/test_economy.gd` [unit]: `t_node_contract` (file_exists)
- `tests/test_journal.gd` [unit]: `t_journal_csv_equals_script_output` (file_exists)
- `tests/test_web_shell.gd` [unit]: `t_web_preset_uses_custom_shell` (file_exists)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
6. **A slot for the backing track** (the designer's own track, arriving later). After this change `music_player.gd` (child `MusicPlayer` of `main`) plays `game/assets/audio/music/main_theme.ogg` looped on the `Music` bus at `music_db` (placeholder −10) if the file exists, and plays nothing (no error, one warning) if it doesn't. Dropping the file in is the whole step later.

Reply in at most 150 words: files changed, node names used, open questions.