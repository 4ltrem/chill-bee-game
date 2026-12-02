Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C20. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Build your part (scripts/) of this change. Bob works on the scenes in parallel; the handoff is your contract. Run `python -I _tools/contract_check.py` before you finish. Where a panel sits, how it opens and what fits on screen come from the designer's Claude Design canvas: read `UI_DESIGN.md` and the matching board in `proposals/design/ui-screens-mockup/project/` for the look and placement of what the spec item asks for. Build only what the spec asks (a board part it does not name, like tabs, waits for a later revision); where the spec text differs, the spec wins. Before writing any `(designer)` row, look for the answer in `UI_DESIGN.md`, the canvas boards, `README.md` (Outstanding TBDs), `proposals/design/ui-screens.md` and `_meta/sessions/*/decisions.md`: if one answers it, apply that answer and cite the file. If the topic is already a listed TBD, build the placeholder, name the TBD and go on; it is not a question. Ask only when none of them covers it. STYLE_GUIDE minimums are approved values, not votes: raise a touch target below 120 px to 120 and a font below 28 px to 28 without asking, and say so in your reply. 

Your contract lines:
- Item 20: the game-side causes of the four set-aside Settings and French-switch tests (`shop_ui.gd`, `farm_ui.gd` and the other labels named there refresh on `NOTIFICATION_TRANSLATION_CHANGED`; the gear's tap opens `SettingsPanel` while a toast shows), named in her report.

Spec text:
20. **The Settings and French-switch tests set aside from 0.3.2** (designer, 2026-11-29, from the 0.3.2 run's T3.4 stop; 0.3.1 item 7's test lines). Today three of Quinn's 0.3.2 tests in `test_carried_d.gd` fail and are set aside as `t_probe_` names, out of `run_tests.gd`: `t_probe_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen` (a real tap on `SettingsButton` does not open `SettingsPanel` while the patch toast shows), `t_probe_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice` (with the Shop open, `TranslationServer.set_locale("fr")` leaves the title, rows and tabs in English when checked at once) and `t_probe_no_listed_label_reads_english_in_french_language_names_untranslated_twice` (labels such as `CentrifugeLabel`, `SellIcon` and the Shop rows' `NameLabel`/`LevelLabel` read English in French). The compiled translations are current (`journal.fr.translation` holds "Boutique"), so each cause is either the game (the gear covered or its tap taken, a label that doesn't refresh on `NOTIFICATION_TRANSLATION_CHANGED`) or the test (checked before the notice lands); Patricia or Quinn names it in the report. After this change all three are renamed back, listed in `run_tests.gd` and green, and the three tr() mutations taken out with them (the bees label, the hive-full line and the Shop tabs skip `tr()`, in `tests/mutations.json` at 0.3.2) are restored, with the two panel-check mutations expecting the panel test again. Also restored: the mutation "the victory shows over an open Settings sheet" (`main.gd`'s `return not any_panel_open()` lets the victory through while `SettingsPanel` shows), taken out 2026-11-29 after `t_victory_waits_for_journal_and_settings_panel_then_shows_twice` missed it in 110 s (likely the same gear tap that doesn't open Settings); it is caught once the Settings cause above is fixed. Set aside with them from the 0.3.2 run's T5.1 stop: `t_probe_adv_locale_switched_with_each_panel_open_stays_open_translated_and_closes_hint_off_on_twice` in `test_adversarial.gd` (with the Shop open, French leaves `ShopTitle` reading "Shop"); it too is renamed back, listed in `run_tests.gd` with its `# goal T5.1` mark, and green. A starting point (designer, 2026-12-01): `_meta/drafts/0.3.3/c17-offscope-french-edits.diff`, Patricia's French-label edits from the C17 fix rounds (`shop_ui.gd` row names, level and gate lines through `tr()`; `farm_ui.gd` re-translating `CentrifugeLabel`); every key it uses exists in `translations/`. It is unfinished: with it, the French-label probe still failed in C17's second fix round, so read it rather than apply it as is.

Recipes: `game/RECIPES.md` says how to add what the game already has (a panel, a corner icon, a translated label, a config value, a Dev button, a toast, their tests). Follow the one that fits instead of working it out again.

Code map of this goal's names (`python -I _tools/code_map.py --for CentrifugeLabel,LevelLabel,NOTIFICATION_TRANSLATION_CHANGED,NameLabel,SellIcon,SettingsButton,SettingsPanel,ShopTitle,TranslationServer,any_panel_open,farm_ui,run_tests,set_locale,shop_ui,t_probe_adv_locale_switched_with_each_panel_open_stays_open_translated_and_closes_hint_off_on_twice,t_probe_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen,t_probe_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice,t_probe_no_listed_label_reads_english_in_french_language_names_untranslated_twice,t_victory_waits_for_journal_and_settings_panel_then_shows_twice,test_adversarial,test_carried_d`; what each script offers and where the nodes sit). Read it first; open a script only for the lines you change.

# Code map for CentrifugeLabel, LevelLabel, NOTIFICATION_TRANSLATION_CHANGED, NameLabel, SellIcon, SettingsButton, SettingsPanel, ShopTitle, TranslationServer, any_panel_open, farm_ui, run_tests, set_locale, shop_ui, t_probe_adv_locale_switched_with_each_panel_open_stays_open_translated_and_closes_hint_off_on_twice, t_probe_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen, t_probe_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice, t_probe_no_listed_label_reads_english_in_french_language_names_untranslated_twice, t_victory_waits_for_journal_and_settings_panel_then_shows_twice, test_adversarial, test_carried_d

Generated by `python -I _tools/code_map.py`; do not edit.

## Scripts

### `farm_ui.gd` — `FarmUI` (Control)

Implements GDD 9 (UI & Screens: farm view HUD) for Prototype 0: money, fill bar, bee counter, paused label,
- Signals: `summary_closed`
- Functions: `enqueue_toast(key: String) -> void`, `clear_toasts() -> void`, `bumble_toast_pending() -> bool`, `toast_showing_key() -> String`, `setup(hive: Hive, centrifuge: Centrifuge, truck: Truck) -> void`, `fit_top_info(obstacles: Array[Rect2], gap: float) -> void`, `restore_top_info() -> void`, `show_summary(jars: int, per_jar: int, total: int) -> void`
- Exports: `count_gap_px = 4.0`
- Config read: `button_screen_margin`, `habitat_thriving`, `toast_seconds`
- Nodes looked up: `AutoTag`, `BeeCountLabel`, `CentrifugeAnchor`, `CentrifugeLabel`, `ForkIcon`, `HarvestFill`, `HiveCountLabel`, `MoneyLabel`, `PatchSlots`, `PausedLabel`, `PhaseToast`, `SummaryJarsLabel`, `SummaryModal`, `SummaryOkButton`, `SummaryTotalLabel`, `SummaryValueLabel`, `ToastLabel`, `TopInfo`
- Nodes created at run time: `FillShape`, `SettingsUI`
- tr() keys: `farm_auto`, `farm_bees`, `farm_hive_full`, `farm_honey`, `summary_jars_sold`, `summary_ok`, `summary_price`, `summary_total`

### `main.gd` (Node3D)

Implements GDD 1 (Primary Game Loop) and 2 (the whole harvest plays on the farm; for uncapping the camera zooms in on the hive and the
- Functions: `show_welcome() -> void`, `at_second_stop() -> bool`, `welcome_active() -> bool`, `fork_available() -> bool`, `sell() -> int`, `load_pile() -> void`, `open_zoom() -> bool`, `spin_tapped() -> void`, `back() -> void`, `advance(delta: float) -> void`, `farm_view_idle() -> bool`, `any_panel_open(ignore_shop: bool = false) -> bool`, `zoom_size() -> float`, `zoom_position() -> Vector3`, `leave_second_stop() -> void`, `second_stop_pose() -> Dictionary`
- Config read: `camera_pan_seconds`, `cell_fly_arc`, `cell_fly_seconds`, `close_delay_seconds`, `frame_rise`, `jar_fly_seconds`, `lid_move_seconds`, `pan_margin`, `pan_zoom_size`, `pile_load_stagger_seconds`, `show_welcome`, `slide_seconds`, `spin_farm_offset_x`, `spin_farm_offset_y`, `spin_farm_visual_px`, `spin_zoom_offset`, `zoom_seconds`, `zoom_size`
- Nodes looked up: `Bees`, `Camera3D`, `Centrifuge`, `CentrifugeIcon`, `FarmUI`, `FarmWorld`, `ForkIcon`, `HabitatPill`, `HarvestUI`, `Hive`, `Honeycomb`, `JarCrate`, `Pile`, `SellIcon`, `SettingsButton`, `ShopPanel`, `SkipIcon`, `SpinGlyph`, `Truck`, `UncapFork`, `WelcomeOverlay`, `ZoomFraming`
- Nodes created at run time: `DevPanel`
- tr() keys: `farm_sell`

### `settings_ui.gd` — `SettingsUI` (Node)

Implements 0.3.1 item 7 (game/specs/0.3.1-playtest-fixes.md): the Settings icon, its sheet and the language switch.
- Functions: `static apply_device_locale() -> void`, `open() -> void`, `close() -> void`, `is_open() -> bool`, `set_language(code: String) -> void`
- Nodes looked up: `SettingsButton`, `SettingsCloseButton`, `SettingsLanguageLabel`, `SettingsPanel`, `SettingsTitle`
- tr() keys: `settings_close`, `settings_language`, `settings_title`

### `shop_ui.gd` — `ShopUI` (Control)

Implements GDD 3 (Tree A: Worker Swarm Count) and 9 (Upgrade Shop panel) for Prototype 0.
- Functions: `is_sheet_open() -> bool`, `set_sheet_open(on: bool) -> void`, `set_tools_open(on: bool) -> void`, `is_tools_open() -> bool`
- Config read: `shop_font_size`, `shop_layout`, `shop_row_height`
- Nodes looked up: `BuyButton`, `Column`, `FarmUI`, `GateLabel`, `JournalButton`, `JournalPanel`, `LevelLabel`, `NameLabel`, `PopupLayer`, `PreviewTile`, `RowTemplate`, `ShopBox`, `ShopCloseButton`, `ShopHeader`, `ShopMoney`, `ShopRows`, `ShopTabs`, `ShopTitle`, `ToolsButton`, `ToolsLabel`
- Nodes created at run time: `ComingSoonLabel`, `Row_`, `ShopButton`, `ShopCloseButton`, `ShopDim`, `ShopHeader`, `ShopMoney`, `ShopTabs`, `ShopTitle`, `UpgradeButton`
- tr() keys: `shop_coming_soon`, `shop_tab_`, `shop_title`, `tools_icon`

## Scene nodes

### `scenes/main.tscn` (164 nodes)

| Node | Type | Parent | Script |
|---|---|---|---|
| `ShopTitle` | Label | `PopupLayer/ShopPanel/ShopBox/ShopHeader/ShopHeaderText` |  |
| `NameLabel` | Label | `PopupLayer/ShopPanel/ShopBox/ShopRows/RowTemplate/RowBox/Info` |  |
| `LevelLabel` | Label | `PopupLayer/ShopPanel/ShopBox/ShopRows/RowTemplate/RowBox/Info` |  |
| `CentrifugeLabel` | Label | `FarmUIRoot/FarmUI` |  |
| `SellIcon` | Button | `FarmUIRoot/FarmUI` | floating_icon.gd |
| `SettingsButton` | Button | `FarmUIRoot/FarmUI` |  |
| `SettingsGlyph` | Node2D | `FarmUIRoot/FarmUI/SettingsButton` |  |
| `SettingsGearBody` | Polygon2D | `FarmUIRoot/FarmUI/SettingsButton/SettingsGlyph` |  |
| `SettingsTooth1` | Polygon2D | `FarmUIRoot/FarmUI/SettingsButton/SettingsGlyph` |  |
| `SettingsTooth2` | Polygon2D | `FarmUIRoot/FarmUI/SettingsButton/SettingsGlyph` |  |
| `SettingsTooth3` | Polygon2D | `FarmUIRoot/FarmUI/SettingsButton/SettingsGlyph` |  |
| `SettingsTooth4` | Polygon2D | `FarmUIRoot/FarmUI/SettingsButton/SettingsGlyph` |  |
| `SettingsGearHole` | Polygon2D | `FarmUIRoot/FarmUI/SettingsButton/SettingsGlyph` |  |
| `SettingsPanel` | PanelContainer | `PopupLayer` | modal_panel.gd |
| `SettingsMargin` | MarginContainer | `PopupLayer/SettingsPanel` |  |
| `SettingsColumn` | VBoxContainer | `PopupLayer/SettingsPanel/SettingsMargin` |  |
| `SettingsTitle` | Label | `PopupLayer/SettingsPanel/SettingsMargin/SettingsColumn` |  |
| `LangRowLabel` | Label | `PopupLayer/SettingsPanel/SettingsMargin/SettingsColumn` |  |
| `LangRow` | HBoxContainer | `PopupLayer/SettingsPanel/SettingsMargin/SettingsColumn` |  |
| `LangEnglishButton` | Button | `PopupLayer/SettingsPanel/SettingsMargin/SettingsColumn/LangRow` |  |
| `LangFrenchButton` | Button | `PopupLayer/SettingsPanel/SettingsMargin/SettingsColumn/LangRow` |  |
| `SettingsCloseButton` | Button | `PopupLayer/SettingsPanel/SettingsMargin/SettingsColumn` |  |

Duplicate names (`find_child` returns the first): `Column` under `FarmUIRoot/FarmUI/Margin` and `WelcomeOverlay/Center` and `VictoryOverlay/Center`, `PreviewTile` under `PopupLayer/ShopPanel/ShopBox/ShopRows/RowTemplate/RowBox` and `FarmUIRoot/FarmUI/QuickBuy/QuickBuyRow`


Reply in at most 150 words: files changed, node names used, open questions.