Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C27. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (quick_buy)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config)
- `tests/test_economy.gd` [unit]: `t_config_placeholders_marked` (game_config), `t_config_011` (game_config), `t_config_012` (game_config)
- `tests/test_helpers_8.gd` [unit]: `_qb_bar` (quick_buy), `_qb_btn` (quick_buy), `_qb_problems` (quick_buy)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_has_no_price_node_button_text_is_the_price_en_fr` (quick_buy)
- `tests/touch_windowed.gd` [touch]: `_run` (game_config)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
27. **More left padding on the quick-buy label** (designer, 2026-11-30, play-test: "the upgrade text of the quick buy needs more padding on the left"). Today `QuickBuyName`'s text starts at the bar's left edge. After this change it starts `quick_buy_label_pad_px` in from the edge (new config, placeholder 16, live in Dev), so it is clear of the bar's rounded corner. The value is a placeholder the designer confirms at play-test.

Reply in at most 150 words: files changed, node names used, open questions.