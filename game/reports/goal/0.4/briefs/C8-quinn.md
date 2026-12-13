Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C8. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_summary_after_sell` (SummaryJarsLabel, SummaryTotalLabel, SummaryValueLabel), `_run` (jar_value)
- `tests/test_autosell.gd` [unit]: `t_autosell_full_bed_leaves_by_itself` (jar_value), `t_autosell_part_load_sells_by_sell` (jar_value), `t_autosell_twice_matches` (jar_value)
- `tests/test_bottling.gd` [unit]: `t_no_continue_button` (farm_ui)
- `tests/test_camera.gd` [unit]: `t_camera_back_from_second_stop` (farm_ui)
- `tests/test_economy.gd` [unit]: `t_economy_removed_jars` (jar_value), `t_earn_and_jar_value` (jar_value), `t_node_contract_012` (SummaryJarsLabel, SummaryTotalLabel, SummaryValueLabel)
- `tests/test_truck.gd` [unit]: `t_summary_after_sell` (SummaryJarsLabel, SummaryTotalLabel, SummaryValueLabel)
- `tests/test_truck_wait.gd` [unit]: `t_truck_sell_with_jar_in_flight_twice_matches` (jar_value)
- `tests/test_zoom.gd` [unit]: `t_zoom_ui_and_camera` (farm_ui)
- `tests/test_zoom2.gd` [unit]: `t_pop_tween_unchanged` (jar_value)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
8. **The "artisanal quality" line in the sale summary** (roadmap row 6; GDD §2 Stage 3: "a summary shows the jars sold, the price per jar and the total, plus tool precision and artisanal quality bonuses once those exist"). Today the sale summary (`farm_ui.gd` `show_summary`, :306) has three lines, jars sold, price per jar and total (`SummaryJarsLabel`, `SummaryValueLabel`, `SummaryTotalLabel` in `main.tscn`), and it shows only after a Sell press (`main.gd` `sell`, :362), not after an Auto-Sell departure. After this change, with Artisanal Branding at level 1 or more, a fourth line `SummaryArtisanalLabel` sits above the total: the artisanal part of the sale, `floor(jars × artisanal_value_per_level × level)`, as "Artisanal quality: +$%d" (French "Qualité artisanale : +%d $"; placeholder wording). The price line shows the full jar value with cents when it has them ("$5.50"). At level 0 the line is hidden. The summary still shows only after a Sell press.

Reply in at most 150 words: files changed, node names used, open questions.