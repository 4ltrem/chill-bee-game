Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C26. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_adversarial.gd` [unit]: `t_adv_victory_with_shop_open_waits_then_shows_hint_off_on_twice` (shop_button)
- `tests/test_carried_a.gd` [unit]: `t_pill_no_button_farm_view_only_money_stays_only_shop_button_opens_shop_twice` (shop_button), `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (shop_button)
- `tests/test_carried_b.gd` [unit]: `t_shop_tap_on_dim_strip_above_sheet_closes_it_twice` (shop_button)
- `tests/test_carried_d.gd` [unit]: `t_probe_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice` (shop_button, shop_title), `t_probe_no_listed_label_reads_english_in_french_language_names_untranslated_twice` (shop_button)
- `tests/test_habitat.gd` [unit]: `t_habitat_pill_order_plus_opens_shop_twice` (shop_button)
- `tests/test_helpers_5.gd` [unit]: `_tl_shop_btn_on` (shop_button), `_tl_place_problems` (shop_button), `_tl_open_check` (shop_button)
- `tests/test_helpers_6.gd` [unit]: `_pt_open_shop` (shop_button)
- `tests/test_hint.gd` [unit]: `t_hint_shop_only_plant_above_sheet_ends_on_patch` (shop_button)
- `tests/test_playtest_a.gd` [unit]: `t_coming_soon_label_visible_translated_contrasts_with_sheet` (shop_button), `t_tab_text_fits_its_button_english_and_french` (shop_button), `t_gear_hidden_under_every_sheet_and_panel_twice` (shop_button)
- `tests/test_previews.gd` [unit]: `t_preview_every_shop_row_has_tile_at_left_in_build_style_twice` (shop_button)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_hidden_in_zooms_panels_and_overlays_twice` (shop_button), `t_quickbuy_clears_shop_journal_sell_hive_count_toast_and_hint_at_720` (shop_button)
- `tests/test_second_stop.gd` [unit]: `_icons_state` (shop_button)
- `tests/test_shop.gd` [unit]: `_shop_open` (shop_button)
- `tests/test_shop_zoom.gd` [unit]: `_zs_btn` (shop_button), `t_shop_in_first_zoom_buy_blocks_input_closes_on_exit` (shop_button), `t_shop_at_second_stop_buy_blocks_crank_closes_on_back` (shop_button)
- `tests/test_tools.gd` [unit]: `t_tools_icon_first_zoom_place_and_farm_view_twice` (shop_button), `t_tools_icon_second_stop_place_and_farm_view_twice` (shop_button)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
26. **The Shop button reads "Boutique" in French** (designer, 2026-11-30, play-test; `french-house-style`: Shop = boutique). Today `ShopButton` reads "Shop" in French: `shop_ui.gd:245` sets `tr("shop_title")` once, when the button is made. After this change it refreshes on `NOTIFICATION_TRANSLATION_CHANGED` like the other labels, so it reads "Boutique" in French from the start and after a switch. Related to item 20, whose French-switch tests should cover it.

Reply in at most 150 words: files changed, node names used, open questions.