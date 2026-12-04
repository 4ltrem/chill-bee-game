Goal agent run `0.3.5`, spec `game/specs/0.3.5-juice-pass.md`, goal C11. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/test_economy.gd` [unit]: `_fp_main` (flower_default), `t_node_contract_011` (Marker3D)
- `tests/test_helpers_1.gd` [unit]: `_mk_icon_rig` (Marker3D)
- `tests/test_helpers_3.gd` [unit]: `_drawn_positions` (Marker3D)
- `tests/test_icons.gd` [unit]: `t_icon_follows_anchor` (Marker3D), `t_icon_hidden_behind_camera` (Marker3D)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
11. **Flower sway, only if the frame budget allows** (rank 8; row 10; drop this item before the run if item 17's report shows no headroom). Today flowers stand still. After this change the shared flower material (`flower_default.tres`) sways by a vertex offset in its shader (`flower_sway_amplitude` 0.03 units at the flower's top, 0 at its base; speed `flower_sway_speed` 1.0), not by per-node tweens. Off with Reduce motion and with `juice_enabled` false (shots stay still).

Reply in at most 150 words: files changed, node names used, open questions.