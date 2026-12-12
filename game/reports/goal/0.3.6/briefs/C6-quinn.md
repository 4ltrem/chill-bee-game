Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C6. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/test_camera.gd` [unit]: `_bucket_boxes` (SpigotJar)
- `tests/test_centrifuge.gd` [unit]: `t_centrifuge_raise_lifts_spigot_and_keeps_jar_on_ground_twice` (SpigotJar)
- `tests/test_economy.gd` [unit]: `t_node_contract_011` (SpigotJar)
- `tests/test_helpers_11.gd` [unit]: `_rc_shop_problems` (PreviewTile)
- `tests/test_helpers_2.gd` [unit]: `_glass_of` (SpigotJar)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (spigot_flow)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (spigot_flow)
- `tests/test_helpers_9.gd` [unit]: `_pv_tile` (PreviewTile), `_pv_row_problems` (PreviewTile), `_pv_style_problems` (PreviewTile)
- `tests/test_lidlock.gd` [unit]: `t_every_shop_row_with_a_png_shows_it_in_its_preview_tile_twice` (PreviewTile)
- `tests/test_lids.gd` [unit]: `t_centrifuge_lid_paths` (SpigotJar), `t_centrifuge_lid_rests_clear` (SpigotJar)
- `tests/test_pour.gd` [unit]: `t_pour_stream_follows_spigot_flow_gone_after_fill_and_landing_jar_squashes_twice` (spigot_flow)
- `tests/test_previews.gd` [unit]: `t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice` (PreviewTile)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_title_reads_the_row_name_en_fr_above_the_preview` (PreviewTile)
- `tests/test_reach.gd` [unit]: `t_spigot_widens_per_level_and_jar_lands_under_tip_twice` (spigot_flow, spigot_widen_per_level), `t_upgrade_rows_show_next_level_icon_plant_patch_single_twice` (spigot_flow)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (spigot_flow)
- `tests/test_spigot.gd` [unit]: `_spigot_level` (spigot_flow), `t_spigot_cost_floor_levels` (spigot_flow), `t_spigot_bottling_time_by_level` (spigot_flow), `t_spigot_jar_flight_unchanged` (spigot_flow)
- `tests/test_tools.gd` [unit]: `t_tools_second_stop_sheet_gearing_spigot_buy_blocks_exits_twice` (spigot_flow)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
6. **The Spigot shows its level's look on the centrifuge** (spigot r1-b, "Y-branches"). Today `centrifuge.tscn` has one `Spigot` mesh, and `centrifuge.gd` `update_spigot_width` (:298) scales its radius by `1 + spigot_widen_per_level x level`. The picked look sits in `props/spigot_levels.tscn` as groups `Level1`..`Level5`, laid out side by side for the vote (each group offset on x). After this change Bob instances the five groups on the centrifuge at the `Spigot`'s spot, so each one's tip meets the bucket wall where the `Spigot` does today. At Spigot Flow level 0 the current `Spigot` shows and every level group is hidden. At level n (1-5) only that level's group shows and the `Spigot` is hidden. The groups keep scale 1 at every level: `spigot_widen_per_level` and its scaling are retired (designer, 12/8: "new look only"). The jar still fills under the spout: the `SpigotJar` spot and the honey stream (drawn above the jar, `centrifuge.gd:860`) don't move. At levels 4 and 5 there is still one stream; the play-test judges whether the extra nozzles need streams too.

Reply in at most 150 words: files changed, node names used, open questions.