Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C15. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_fork.gd` [unit]: `_fork_setup` (heated_fork), `_fork_expected` (heated_fork), `t_fork_reach_by_level` (fork_reach, heated_fork), `t_fork_post_auto_yield_bonus` (heated_fork)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (heated_fork)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (heated_fork)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (heated_fork)
- `tests/test_tools.gd` [unit]: `t_tools_first_zoom_sheet_fork_only_buy_blocks_exits_twice` (heated_fork)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
15. **The fork uncaps under its tines, not under the pointer** (designer, 2026-11-26, play-test: "the hitbox of the fork should be around the model not the cursor"; picked: the tines' footprint). Today `honeycomb.gd` uncaps the cell under the pointer's ray plus every capped cell within `reach_radius()` of it. After this change the cells uncapped are those under the fork's head where it sits over the comb (the tines' width across, as drawn), so what the player sees the fork touch is what uncaps; Heated Fork reach widens that footprint as it widened the radius. With item 13, nothing uncaps while the fork is still travelling out.

Reply in at most 150 words: files changed, node names used, open questions.