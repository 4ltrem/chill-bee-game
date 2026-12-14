# Quinn: the test runner. Tests live in test_*.gd, one file per area (each extends the one before it, test_base.gd first).
#   Godot --headless --path game --script res://tests/run_tests.gd
# See test_base.gd for the rules. Exit 0 only if every test passed AND "RAN n of n" printed with n == the number of tests.
extends "res://tests/test_spigot_levels.gd"


# Tests that stay at x1 (they read the wall clock on purpose). The ONE place; every other test runs at CB_TIME_SCALE. Empty since plan Q2
# (2026-11-28): the former X1 tests read game time or `_real_us()` (test_base.gd) and pass at any scale. Kept so CB_SKIP_X1 and old command lines work.
const X1_TESTS: Array[String] = []

# Per-frame samplers: each sets Engine.time_scale = 1.0 itself (1/60 s of game time per frame) and needs small frames. They run in the
# `--fixed-fps 60` shard (plan task G3), where frames do not wait, so x1 is faster than real time. Not read by this runner.
# t_pop_tween_unchanged is NOT here: under fixed 1/60 s steps it misses the pop's peak (1.185 vs 1.3); it sets x1 itself and runs in a normal shard.
const FIXED_FPS_TESTS: Array[String] = [
	"t_jar_fills_then_lid",               # samples a 1.0 s honey rise per frame
	"t_lid_close_never_clips_hive",       # T14.5: the real Back press, sampled at every rendered frame
	"t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice",   # T13.1: per-frame fork samples against +-0.05 s
	"t_juice_on_and_off_replays_end_with_equal_money_health_and_game_time_twice",   # 0.3.5 T1.2: replays one drag motion per frame, as the 0.1.3 fixture
	"t_replay_fill_and_back", "t_replay_without_back_stays_in_zoom",   # 0.3.6 item 4: replay one drag motion per frame (each sets x1 itself)
]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame   # root has finished setting up its children; add_child is safe from here
	fi = FarmInput.new(self)
	var tests: Array[String] = [
		# economy (unchanged)
		"t_cost_formula", "t_cost_max_level", "t_buy_deducts_and_levels", "t_buy_blocked_unaffordable",
		"t_fill_multiplier", "t_bee_count", "t_fill_multiplier_is_bees_over_base", "t_economy_removed_jars",
		"t_earn_and_jar_value", "t_drawn_count_capped",
		# contract and config (new values, retired values, retired scene)
		"t_node_contract", "t_flower_patch_b", "t_config_values", "t_config_placeholders_marked", "t_retired_api_gone",
		# hive: fill by frames and slots, risen frame, overflow of one hive, scrape
		"t_fill_time_level0", "t_fill_time_with_levels", "t_hive_rate_is_live", "t_fill_in_order_slot_by_slot",
		"t_risen_frame_never_fills", "t_deep_bar_keeps_scene_origin_after_raise_and_lower", "t_overflow_one_hive_then_pause", "t_became_full_once_while_filling",
		"t_became_full_count_full_overflow", "t_scrape_value", "t_scrape_rules", "t_next_frame_to_harvest",
		"t_lowered_frame_comes_back_empty_then_fills", "t_harvest_holds_anchor_spin_below",
		# centrifuge: bucket, lid, turns, floor bottling
		"t_bucket_capacity_and_states", "t_lid_close_and_signal", "t_turns_per_jar", "t_crank_enabled_flag",
		"t_hold_at_cap", "t_hold_ramp_is_visual_only", "t_hold_never_slower", "t_hold_release_stops",
		"t_tap_cap", "t_tap_cap_is_live", "t_crank_ignored_outside_cranking", "t_real_mouse_taps_crank",
		"t_real_touch_taps_crank", "t_button_press_is_not_a_crank",
		"t_bottling_timing", "t_bottling_time_is_live", "t_bottling_floor_and_leftover_carry", "t_leftover_adds_no_turns",
		"t_bottling_35_single_cells_is_2_jars", "t_pile_unit",
		# truck (unchanged) and the wheels
		"t_truck_full_and_can_sell", "t_truck_sell_credits_at_once", "t_truck_crate_while_away",
		"t_truck_return_loads_crate", "t_truck_home_loads_crate_without_trip","t_truck_trip_time_is_live", "t_truck_wheels_roll_with_travel",
		# the zoom, through real input
		"t_zoom_ui_and_camera", "t_zoom_bucket_lid_pile_flow", "t_back_after_one_frame", "t_back_keeps_half_frame",
		"t_fork_rules", "t_fork_shows_while_cranking_and_state_table", "t_no_crank_during_zoom",
		"t_zoom_fill_and_bottling_keep_running",
		"t_scrape_then_back_in_pop_window_bucket", "t_scrape_then_back_in_pop_window_pile", "t_resume_pending_pile_loads_while_zoom_open",
		"t_pop_tween_unchanged", "t_focus_styles",
		# floating icons (unchanged) and icon sizes
		"t_icon_follows_anchor", "t_icon_hidden_behind_camera", "t_icon_touch_area_in_scene",
		# dev mode
		"t_dev_mode_setting", "t_dev_no_panel_when_off",
		"t_dev_panel_when_on", "t_dev_max_tap_rate", "t_dev_bottling_seconds", "t_dev_save_reset_roundtrip",
		"t_dev_save_only_edited_values", "t_dev_user_file_ignored_when_off", "t_dev_backquote_opens", "t_dev_three_finger_opens", "t_dev_actions",
		"t_dev_physical_key_toggles", "t_dev_button_opens_panel", "t_dev_button_clear_of_hud",
		"t_dev_show_ui_bounds",
		# 0.1.1 play-test fixes
		"t_dev_ui_bounds_collects_controls", "t_overlap_helper_can_fail", "t_rim_measure_can_fail", "t_config_011", "t_dev_panel_has_lid_values",
		"t_node_contract_011", "t_hive_footprint_and_frames", "t_hive_lid_open_path", "t_hive_lid_close_path", "t_hive_lid_leaning_pose",
		"t_centrifuge_lid_paths", "t_barrel_eases_to_stop", "t_heap_shows_every_cell", "t_pile_shows_every_cell", "t_jar_fills_then_lid",
		"t_truck_and_crate_jars_full_with_lids", "t_wheel_rims", "t_cell_width_at_zoom",
			# 0.1.2 bottling and sale (written from game/specs/0.1.2-bottling-and-sale.md before the code)
			"t_zoom_view_option_a", "t_hive_size_vs_truck", "t_centrifuge_lid_rests_clear", "t_flight_judge_can_fail", "t_start_helper_can_fail",
			"t_continue_finder_can_fail", "t_node_contract_012", "t_config_012", "t_crate_shows_empties", "t_jar_flights_to_spigot_and_truck",
			"t_jar_lands_in_crate_when_truck_away", "t_crate_fulls_fly_to_truck_on_return", "t_bottling_starts_by_itself", "t_no_continue_button",
			"t_summary_after_sell",
			# 0.1.3a speed (written from game/specs/0.1.3-next-revision.md before the code)
			"t_speed_jar_cycle", "t_speed_lid_lift", "t_speed_cell_flight", "t_speed_hotkeys", "t_speed_tag", "t_speed_reset",
			"t_no_wall_clock_in_scripts",
			# 0.1.3b layout (written from game/specs/0.1.3-next-revision.md before the code)
			"t_layout_no_jar_outside_crate", "t_layout_truck_wheels_on_ground", "t_layout_hive_scale_follows_config", "t_layout_objects_on_cells",
			# 0.1.3c camera (written from game/specs/0.1.3-next-revision.md before the code)
			"t_camera_first_zoom_cells", "t_camera_harvest_zoom_offset_moves_fork", "t_camera_deep_frame_fork_icon_clear_of_top_cell","t_camera_first_zoom_in_frame", "t_camera_first_zoom_v7", "t_camera_second_stop_in_frame",
			"t_camera_second_stop_hive_share", "t_camera_second_stop_hud_clear", "t_camera_back_from_second_stop", "t_camera_pan_seconds",
			"t_camera_pan_follows_time_scale", "t_camera_helpers_can_fail", "t_camera_lid_lean_matches_hive", "t_camera_lid_component_shared",
			# 0.1.3c second-stop input paths (real taps)
			"t_second_stop_back_tap", "t_second_stop_spin_icon_tap", "t_second_stop_fork_icon_tap",
			"t_icons_never_overlap",
			# 0.1.3 play-test (2026-11-06)
			"t_pan_after_all_frames_uncapped", "t_pan_after_back_then_harvest_again", "t_icons_above_props", "t_spin_icon_in_first_zoom",
			# 0.1.4 item 2 (written from game/specs/0.1.4-ui-placement.md before the code)
			"t_hud_no_overlap_no_cutoff", "t_buttons_at_anchor_or_clamped", "t_buttons_clamped_when_anchor_off_screen",
			"t_harvest_hidden_at_second_stop", "t_spin_placed_by_scene",
			# 0.1.4 items 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 (written from game/specs/0.1.4-ui-placement.md before the code)
			"t_back_fixed_top_right", "t_speed_tag_below_labels",
				# 0.1.4 item 10 (written from game/specs/0.1.4-ui-placement.md before the code)
				"t_combs_visible_in_hive", "t_combs_fill_frame_and_hive_whole", "t_combs_holders_follow_shown_bar", "t_combs_scraper_head_follows_frame",
				# 0.1.4 item 11 (written from game/specs/0.1.4-ui-placement.md before the code)
				"t_spin_from_farm_goes_to_second_stop", "t_spin_from_first_zoom_goes_to_second_stop",
					# 0.1.4 item 12 (written from game/specs/0.1.4-ui-placement.md before the code)
					"t_no_motor_in_phase_1", "t_no_spin_farm_view_without_motor", "t_no_spin_after_pour_farm_view",
					"t_spin_after_pour_farm_view_with_motor", "t_no_spin_first_zoom_without_motor",
					# 0.1.4 item 13 (written from game/specs/0.1.4-ui-placement.md before the code)
					"t_centrifuge_label_on_centrifuge",
					# 0.1.4 item 14 (written from game/specs/0.1.4-ui-placement.md before the code)
					"t_hive_five_upright_frames_four_walls", "t_raised_frame_cells_fill_and_size", "t_lid_closes_clear_of_walls",
						"t_raised_frame_cells_aligned", "t_hive_frames_cells_aligned", "t_lid_close_never_clips_hive",
						"t_raised_frame_collider_covers_drawn_cell",
						# 0.1.4 item 15 (written from game/specs/0.1.4-ui-placement.md before the code)
						"t_crank_pauses_on_back_and_resumes_on_spin", "t_paused_crank_never_finishes_in_farm_view",
						# 0.2 items 1, 2, 3, 4, 5, 6, 7, 8 (written from game/specs/0.2-first-automation.md before the code)
						"t_shop_costs_floor_base_growth", "t_shop_buy_deducts_and_levels", "t_shop_buttons_disabled_unaffordable_maxed_locked",
						"t_shop_rows_order_and_level_text", "t_shop_auto_sell_locked_until_delivery_1", "t_shop_buy_button_real_click_twice",						"t_shop_no_row_overlaps_other_controls",
						# 0.2 item 2 (written from game/specs/0.2-first-automation.md before the code)
						"t_flight_fill_rate_level3", "t_flight_bee_visual_speed_capped",
						# 0.2 item 3 (written from game/specs/0.2-first-automation.md before the code)
						"t_fork_reach_by_level", "t_fork_post_auto_yield_bonus", "t_fork_prop_follows_drag_twice", "t_fork_head_colour_by_level",
							# 0.2 item 4 (written from game/specs/0.2-first-automation.md before the code)
							"t_gearing_gears_visible_by_level", "t_gearing_gears_turn_opposite_twice", "t_gearing_turns_by_level",
							"t_gearing_bottling_time_unchanged", "t_gearing_own_motor_cut",
								# 0.2 item 5 (written from game/specs/0.2-first-automation.md before the code)
								"t_delivery_look_groups_by_level", "t_delivery_stacks_not_flame_material", "t_delivery_trip_time_by_level",
									# 0.2 item 6 (written from game/specs/0.2-first-automation.md before the code)
									"t_autosell_full_bed_leaves_by_itself", "t_autosell_not_owned_full_bed_waits",
									"t_autosell_part_load_sells_by_sell", "t_autosell_twice_matches",
										# 0.2 item 7 (written from game/specs/0.2-first-automation.md before the code)
										"t_phase2_auto_sell_sets_once_toast_once", "t_phase2_locked_auto_sell_keeps_phase_1",
											# 0.2 item 8 (written from game/specs/0.2-first-automation.md before the code)
											"t_journal_csv_every_key_en_and_fr", "t_journal_tr_follows_locale", "t_journal_panel_text_matches_csv_twice",
											"t_journal_csv_equals_script_output",
												# 0.2 item 11 (written from game/specs/0.2-first-automation.md before the code)
												"t_lid_still_crank_and_gear1_turn_twice",
													# 0.2 item 12 (written from game/specs/0.2-first-automation.md before the code)
													"t_spigot_cost_floor_levels", "t_spigot_bottling_time_by_level", "t_spigot_jar_flight_unchanged",
														# 0.2 item 13 (written from game/specs/0.2-first-automation.md before the code)
														"t_truck_sell_waits_for_jar_in_flight", "t_truck_autosell_waits_for_jar_in_flight", "t_truck_jar_after_departure_goes_to_crate",
	"t_truck_sell_with_jar_in_flight_twice_matches", "t_truck_sits_still_for_engine_start_then_moves",
															# 0.2 item 14 (written from game/specs/0.2-first-automation.md before the code)
															"t_shop_seven_rows_on_screen_no_scroll",
											# 0.2 item 10 (written from game/specs/0.2-first-automation.md before the code)
											"t_fork_returns_to_icon_twice",
											# 0.2 item 9 (written from game/specs/0.2-first-automation.md before the code)
											"t_zoom_end_farm_pose_then_spin_second_stop_twice",
											# 0.2 item 15 (written from game/specs/0.2-first-automation.md before the code)
											"t_shop_in_first_zoom_buy_blocks_input_closes_on_exit", "t_shop_at_second_stop_buy_blocks_crank_closes_on_back",
											"t_shop_compact_layout_nothing_in_zoom",
		# 0.3 item 1 (written from game/specs/0.3-course-build.md before the code)
		"t_welcome_shows_title_and_play_only", "t_welcome_world_idle_then_play_twice", "t_welcome_off_by_default_in_tests",
		"t_welcome_play_text_translated_title_not",
		# 0.3 item 2
		"t_habitat_start_cap_thriving_once", "t_habitat_pill_order_plus_opens_shop_twice",
		# 0.3 item 3
		"t_patch_plant_steps_group_health_twice",
		# 0.3 item 4 (written from game/specs/0.3-course-build.md before the code)
		"t_bumble_visitor_toast_journal_unlock_twice",
		# 0.3 item 5
		"t_victory_delay_show_close_once_per_farm", "t_victory_waits_for_farm_view",
		# 0.3 item 6
		"t_skip_icon_reaches_thriving_free_twice", "t_skip_icon_farm_view_only",
		# 0.3.1 item 4 (written from game/specs/0.3.1-playtest-fixes.md before the code)
		"t_hint_texts_match_content", "t_hint_waits_for_play_then_starts_twice", "t_hint_skip_ends_for_good_twice",
		# 0.3.2 item 1 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code): back in the suite (was set aside 2026-11-23: hung after the crank; WALK markers in test_helpers_4.gd _hi_walk)
		"t_hint_steps_follow_state_in_order_twice",
		"t_hint_shop_only_plant_above_sheet_ends_on_patch",
		"t_hint_hidden_under_journal_and_victory_twice", "t_hint_leaving_shows_step_that_fits_twice",
		# 0.3.1 item 8 (written from game/specs/0.3.1-playtest-fixes.md before the code)
		"t_tools_icon_first_zoom_place_and_farm_view_twice", "t_tools_icon_second_stop_place_and_farm_view_twice",
		"t_tools_first_zoom_sheet_fork_only_buy_blocks_exits_twice", "t_tools_second_stop_sheet_gearing_spigot_buy_blocks_exits_twice",
		"t_tools_sheet_closes_when_zoom_ends_on_its_own_twice", "t_tools_leaves_shop_tab_alone_twice",
		"t_tools_shop_layout_zero_never_shows", "t_tools_label_and_title_read_outils_in_french",
		# 0.3.2 item 17 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code)
		"t_web_preset_uses_custom_shell", "t_web_shell_is_branded_loader_with_progress",
		# 0.3.2 item 2 (test_playtest_a.gd, test_playtest_b.gd; written from game/specs/0.3.2-tests-and-quick-buy.md before the code)
		"t_settings_gear_opens_panel_languages_close_dim_twice", "t_coming_soon_label_visible_translated_contrasts_with_sheet",
		"t_tab_text_fits_its_button_english_and_french", "t_fork_fill_covers_whole_circle_at_full_hive",
		"t_floating_icon_circles_are_smooth", "t_gear_hidden_under_every_sheet_and_panel_twice",
		"t_gear_clears_pill_and_skip_hidden_in_both_zooms",
		"t_spin_circle_equals_fork_in_farm_view_and_first_zoom_glyph_inside",
		"t_lid_opens_fully_before_first_pile_cell_lands_then_closes_twice",
		"t_paused_crank_spin_in_first_zoom_reaches_second_stop_and_resumes_twice",
		# 0.3.2 item 3 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_carried_a.gd, test_carried_b.gd)
		# 0.3.1 T3.1 (test_carried_b.gd; goal T3.3)
		"t_shop_tabs_hold_their_rows_coming_soon_reopens_on_last_tab_twice", "t_shop_header_money_follows_purchase_twice",
		"t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab", "t_shop_tap_on_dim_strip_above_sheet_closes_it_twice",
		"t_shop_compact_layout_lists_all_eight_rows_no_tabs",
		# 0.3.1 T1.1 (test_carried_a.gd; goal T3.1)
		"t_pill_no_button_farm_view_only_money_stays_only_shop_button_opens_shop_twice",
		"t_journal_icon_hidden_before_thriving_opens_entry_not_shop_hidden_in_zooms_twice",
		"t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors",
		# 0.3.1 T2.1 (test_carried_a.gd; goal T3.2)
		"t_patch_toast_waits_for_shop_close_then_shows_toast_seconds_twice",
		"t_last_patch_shows_only_bumble_toast_after_close_victory_after_it",
		"t_phase2_toast_shows_and_reset_habitat_empties_queue",
		# 0.3.1 T5.1 (test_carried_c.gd; goal T3.4)
		"t_dev_show_welcome_and_show_victory_buttons_show_their_overlays_twice",
		"t_dev_plus_one_patch_free_and_health_almost_thriving_buttons_twice",
		"t_dev_reset_habitat_and_unlock_journal_buttons_twice",
		# 0.3.1 T6.1 (test_carried_c.gd; goal T3.5)
		"t_fork_icon_has_fork_shape_and_no_harvest_text", "t_harvest_fill_rises_with_hive_and_stays_behind_fork",
		"t_centrifuge_icon_has_honey_drop_shape_and_no_spin_text", "t_back_button_has_arrow_shape_and_no_back_text",
		# 0.3.1 T7.1 (test_carried_d.gd; goal T3.6)
		"t_gear_top_right_at_least_120_clear_of_skip_pill_and_money",
		# restored from t_probe_ (0.3.3 item 20): the French switch, untranslated-label and Settings/Journal panel tests
		"t_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice",
		"t_no_listed_label_reads_english_in_french_language_names_untranslated_twice",
		"t_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen",
		"t_victory_waits_for_journal_and_settings_panel_then_shows_twice",
		# restored from t_probe_ (0.3.3 item 13: portrait fork icon anchor and second-stop camera size fixed)
		"t_back_button_leaves_first_zoom_and_second_stop_twice",
		# 0.3.2 item 4 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_gearing.gd)
		"t_gearing_second_crank_late_clock_turns_gears_and_pours",
		# 0.3.2 item 6 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_quickbuy.gd, helpers in test_helpers_8.gd)
		"t_quickbuy_shows_lowest_price_row_name_and_price_en_fr_hides_when_none_left", "t_quickbuy_cheaper_later_row_wins_tie_goes_to_earlier_row",
		"t_quickbuy_buy_pays_levels_up_and_shows_next_twice", "t_quickbuy_buy_greyed_below_price_twice",
		"t_quickbuy_patch_from_bar_health_toast_at_once_seen_twice", "t_quickbuy_patch_from_bar_ends_hint",
		"t_quickbuy_hidden_in_zooms_panels_and_overlays_twice", "t_quickbuy_hidden_under_welcome_and_victory_overlays_twice",
		"t_quickbuy_clears_shop_journal_sell_hive_count_toast_and_hint_at_720", "t_quickbuy_never_shows_with_bottom_slot_zero_or_shop_layout_zero",
		"t_dev_bottom_slot_button_switches_bar_and_shows_value_twice", "t_quickbuy_has_no_price_node_button_text_is_the_price_en_fr",
			# 0.3.2 item 7 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_previews.gd, helpers in test_helpers_9.gd)
			"t_preview_every_shop_row_has_tile_at_left_in_build_style_twice", "t_preview_shop_rows_no_overlap_every_tab_on_screen_hive_five_twice",
			"t_preview_tools_first_zoom_row_has_tile_twice", "t_preview_tools_second_stop_rows_have_tiles_twice",
			"t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice",
			# 0.3.2 item 9 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_habitat_bar.gd)
			"t_habitat_bar_label_and_fill_follow_health_at_start_patch_thriving_twice", "t_habitat_glyph_is_petals_around_a_centre_not_one_circle",
			"t_habitat_bar_pill_clears_gear_skip_icon_and_money_at_720_twice",
		# 0.3.2 item 5 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_adversarial.gd, helpers in test_helpers_10.gd)
		"t_adv_double_tap_shop_settings_journal_same_frame_and_two_frames_hint_off_on_twice",
		"t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice",
		"t_adv_double_tap_sell_and_summary_ok_pays_once_hint_off_on_twice",
		"t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice",
		"t_adv_double_tap_tools_back_spin_at_second_stop_same_frame_and_two_frames_hint_off_on_twice",
		"t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice",
		"t_adv_back_at_uncapping_crank_and_bottling_hint_off_on_twice",
		"t_adv_app_pause_at_uncapping_crank_and_bottling_hint_off_on_twice",
		# goal T5.1 (restored from t_probe_, 0.3.3 item 20): English left in French with a panel open
		"t_adv_locale_switched_with_each_panel_open_stays_open_translated_and_closes_hint_off_on_twice",
		"t_adv_toast_queued_with_each_panel_open_waits_or_is_seen_then_shows_full_time_hint_off_on_twice",
		"t_adv_victory_with_shop_open_waits_then_shows_hint_off_on_twice",
		# 0.3.2 item 8 (written from game/specs/0.3.2-tests-and-quick-buy.md before the code; test_zoom_hint.gd)
		# goal T8.1 (restored from t_probe_, 0.3.3 item 21): the two 0.3.2 item 8 zoom-hint tests (no bubble with show_hint on; fork hidden after Back)
		"t_zoom_hintlabel_hidden_while_capped_shows_all_uncapped_twice",
		"t_crank_label_reads_only_jar_count_bubble_keeps_hint_uncap_and_hint_crank_twice",
		# 0.3.3 item 15 (written from game/specs/0.3.3-playtest-fixes.md before the code): the fork uncaps under its head, not under the pointer
		"t_fork_uncaps_under_head_not_pointer_heated_one_widens",
		# 0.3.3 item 16 (written from game/specs/0.3.3-playtest-fixes.md before the code): the hint_habitat step and its glow
		"t_hint_habitat_step_glow_tap_timeout_shop_skip_off_twice",
		# 0.3.3 item 19 (written from game/specs/0.3.3-playtest-fixes.md before the code): a wider Spigot, per-level upgrade icons, the Heated Fork's ReachRing
		"t_spigot_widens_per_level_and_jar_lands_under_tip_twice", "t_upgrade_rows_show_next_level_icon_plant_patch_single_twice",
		"t_quickbuy_preview_shows_icon_of_level_buy_gives_twice", "t_reach_ring_hidden_in_play_shown_in_ui_bounds_hidden_after_twice",
		"t_reach_ring_size_equals_uncap_footprint_and_grows_with_level_twice", "t_uncap_reach_is_an_ellipse_and_ring_semi_axes_equal_it_twice",
		# 0.3.3 item 18 (written from game/specs/0.3.3-playtest-fixes.md before the code): the quick-buy label says what the upgrade does
		"t_quickbuy_name_label_is_row_note_not_row_name_en_fr_after_buy_twice",
		# 0.3.5 play-test 12/6 (test_quickbuy.gd): short one-line effect text, the name above the preview, Journal and Shop as drawn gold circles
		"t_quickbuy_every_quick_note_fits_one_line_in_the_bar_en_fr", "t_quickbuy_title_reads_the_row_name_en_fr_above_the_preview",
		"t_journal_and_shop_buttons_have_no_text_a_glyph_120_px_and_do_not_overlap",
		# 0.3.3 item 12 (written from game/specs/0.3.3-playtest-fixes.md before the code): what each upgrade does, on its row (test_rowdesc.gd, helpers in test_helpers_12.gd)
		"t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice", "t_rowdesc_tools_rows_have_desc_and_note_en_fr_twice",
		"t_rownote_number_read_from_config_swarm_20_percent_and_every_row_twice", "t_rownote_hidden_at_max_level_shown_below_twice",
		"t_rowdesc_rows_no_overlap_every_tab_on_screen_hive_five_at_720_twice", "t_rowdesc_language_switch_updates_open_shop_rows_twice",
		# 0.3.3 item 22 (the 0.3.2 test lines that never got a test; test_lidlock.gd): T10.1 Close without text, T11.1 no spinning with the lid off, T14.1 every PNG shown
		"t_shop_close_button_has_no_text_and_its_x_draws_inside_it_twice",
		"t_after_bottling_with_pile_spin_crank_tap_and_hold_do_nothing_until_lid_is_on_twice",
		"t_every_shop_row_with_a_png_shows_it_in_its_preview_tile_twice",
		# 0.3.3 item 13 (written from game/specs/0.3.3-playtest-fixes.md before the code): the fork comes out of the Harvest circle and goes back into it (test_fork_return.gd)
		"t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice",
		# 0.3.4 item 7 (written from game/specs/0.3.4-audio.md before the code; test_audio.gd): the Sound and Music switches
		"t_settings_sound_music_switches_mute_own_bus_only_twice", "t_settings_sound_music_rows_read_sons_musique_in_french_twice",
		"t_settings_audio_choice_survives_reload_of_settings_json_twice",
		# 0.3.4 item 3 (written from game/specs/0.3.4-audio.md before the code; test_sfx.gd): the moments the one SFX player plays (T3.1)
		"t_sfx_real_drag_over_three_cells_uncap_pops_gapped_and_cells_land_twice", "t_sfx_bottling_plays_lid_pop_then_jar_clink_on_landing_twice",
		"t_sfx_sale_plays_coins_once_then_truck_start_then_drive_off_after_delay_twice",
		# 0.3.5 play-test rows 3, 4, 8, 9, 12 (test_sfx.gd): money on return, coin stack, coin icon, sale_coins on landing, truck_arrive, upgrade pitch
		"t_truck_sale_money_waits_for_return_with_coin_stack_on_bed_twice", "t_money_counter_has_coin_icon_left_of_the_label_twice",
		"t_truck_sold_jars_ride_out_on_the_bed_until_the_return_leg_twice", "t_sale_coins_fly_to_the_coin_icon_twice",
		"t_sale_coins_plays_on_landing_not_at_the_sale_twice", "t_truck_arrive_plays_once_at_the_start_of_the_return_leg_twice", "t_truck_arrive_volume_rises_over_the_return_leg_twice",
		"t_buy_upgrade_pitch_rises_with_level_and_caps_twice",
		"t_sfx_shop_buy_plays_buy_upgrade_not_ui_tap_and_dev_level_set_plays_neither_twice", "t_sfx_quickbuy_press_plays_buy_upgrade_not_ui_tap_twice",
		"t_sfx_planting_plays_patch_dig_then_patch_thump_after_delay_twice", "t_sfx_hint_appear_plays_once_per_new_step_twice",
		"t_sfx_shop_open_close_plays_panel_open_then_panel_close_twice", "t_sfx_settings_tap_plays_ui_tap_twice", "t_sfx_victory_plays_once_per_farm_twice",
		# 0.3.4 item 4 (written from game/specs/0.3.4-audio.md before the code; test_variants.gd): the variants, never a repeat (T4.1)
		"t_sfx_eight_sales_never_repeat_sale_coins_variant_and_use_more_than_one_twice", "t_sfx_hint_steps_zero_and_one_play_hint_appear_variants_zero_and_one_twice",
		# 0.3.4 item 5 (written from game/specs/0.3.4-audio.md before the code; test_loops.gd): the loops that follow the game (T5.1)
		"t_sfx_meadow_starts_with_game_and_hum_loops_at_farm_level_twice", "t_sfx_hum_tweens_to_hive_level_in_zoom_and_back_twice",
		"t_sfx_crank_loop_plays_gearing_level_file_and_follows_spin_twice",
		# 0.3.4 item 6 (written from game/specs/0.3.4-audio.md before the code; test_music.gd): the backing-track slot, no file (T6.1)
		"t_music_player_plays_nothing_when_main_theme_ogg_is_absent_twice",
		# 12/6 settings pass (test_music.gd): the real track, volume sliders, drawn pill switches, fit, composer credit
		"t_music_player_loads_main_theme_ogg_and_plays_at_music_db_twice",
		"t_settings_volume_sliders_set_bus_volume_zero_mutes_hundred_default_and_survive_reload_twice", "t_settings_volume_defaults_are_music_half_sfx_full_twice",
		"t_settings_switches_are_drawn_pills_at_least_120_by_60_with_matching_touch_rect_twice",
		"t_settings_sheet_fits_viewport_and_credit_under_music_slider_reads_en_fr_twice",
		# 0.3.4 item 8 (written from game/specs/0.3.4-audio.md before the code; test_sounds.gd): every sound in Dev with a play button (T8.1)
		"t_dev_sounds_every_play_button_adds_its_moment_id_to_played_twice",
		# 0.3.5 item 1 (written from game/specs/0.3.5-juice-pass.md before the code; test_juice.gd, helpers in test_helpers_13.gd): the one juice player (T1.1, T1.2)
		"t_juice_disabled_harvest_to_sale_and_direct_bursts_play_nothing_twice", "t_juice_bursts_never_push_live_particles_past_the_cap_twice",
		"t_juice_cull_offscreen_burst_adds_nothing_on_screen_plays_cull_off_plays_twice",
		"t_juice_on_and_off_replays_end_with_equal_money_health_and_game_time_twice",
		# 0.3.6 item 4 (written from game/specs/0.3.6-after-final-polish.md before the code; test_replay.gd): the re-recorded drag fixture, tines over the comb (T4.1)
		"t_replay_fill_and_back", "t_replay_without_back_stays_in_zoom",
		# 0.3.6 item 5 (written from game/specs/0.3.6-after-final-polish.md before the code; test_audio_exit.gd): no looping player plays or holds a playback at tree exit (T5.1)
		"t_audio_exit_leaves_no_looping_player_playing_or_holding_a_playback_twice",
			# 0.3.5 item 11 (written from game/specs/0.3.5-juice-pass.md before the code; test_flower_sway.gd): flower sway off with Reduce motion / juice off (T11.1)
			"t_flower_sway_amplitude_is_zero_with_reduce_motion_on_twice", "t_flower_sway_amplitude_is_zero_with_juice_disabled_twice",
		# 0.3.5 item 5 (written from game/specs/0.3.5-juice-pass.md before the code; test_pour.gd): pour stream and landing squash (T5.1)
		"t_pour_stream_follows_spigot_flow_gone_after_fill_and_landing_jar_squashes_twice", "t_one_pour_stream_over_visible_jar_from_spigot_height_twice",
		"t_lid_pop_peaks_at_lid_pop_scale_and_returns_to_rest_twice",
		# 0.3.5 item 2 (written from game/specs/0.3.5-juice-pass.md before the code; test_reduce_motion.gd, helpers in test_helpers_13.gd): the Reduce motion switch (T2.1)
		"t_reduce_motion_uncap_keeps_cell_pop_but_no_flake_or_droplet_burst_twice", "t_reduce_motion_sale_adds_no_coins_but_label_reaches_new_value_twice",
		"t_reduce_motion_switch_default_off_and_survives_reload_of_settings_json_twice", "t_reduce_motion_row_reads_reduire_les_animations_in_french_twice",
		# 0.3.5 item 3 (written from game/specs/0.3.5-juice-pass.md before the code; test_uncap.gd, helpers in test_helpers_14.gd): the uncapping pop and particles (T3.1)
		"t_uncap_three_cells_play_three_uncap_bursts_and_pop_peaks_at_cell_pop_scale_twice", "t_uncap_sweep_never_makes_more_live_particles_than_the_per_sweep_cap_twice",
		# 0.3.5 item 4 (written from game/specs/0.3.5-juice-pass.md before the code; test_stream.gd): honey streams on the centrifuge glass (T4.1)
		"t_spin_stream_runs_while_spinning_stops_with_barrel_and_when_camera_leaves_twice",
		# 0.3.5 item 6 (written from game/specs/0.3.5-juice-pass.md before the code; test_sale.gd, helpers in test_helpers_15.gd): the sale: coins, count-up, truck bob (T6.1)
		"t_sale_money_is_new_at_once_label_counts_up_and_coins_fly_then_are_gone_twice", "t_sale_truck_mesh_bobs_within_amplitude_while_trip_position_matches_juice_off_twice",
		# 0.3.5 item 8 (written from game/specs/0.3.5-juice-pass.md before the code; test_patch.gd, helpers in test_helpers_16.gd): patch petals and the Habitat bar tween (T8.1)
		"t_patch_dev_plant_adds_petals_health_at_once_and_bar_reaches_new_value_after_tween_twice",
		"t_patch_shop_buy_and_skip_icon_also_burst_petals_and_tween_the_bar_twice",
		"t_patch_bar_blossom_icon_bounces_once_and_returns_to_rest_twice",
		# 0.3.5 item 7 (written from game/specs/0.3.5-juice-pass.md before the code; test_ui_press.gd, helpers in test_helpers_17.gd): press squash, icon bob, sheet slide input (T7.1)
		"t_pressed_button_squashes_to_press_scale_and_touch_rect_never_shrinks_twice", "t_two_bobbing_icons_drawn_circles_never_meet_over_a_full_bob_period_twice",
		"t_shop_row_tap_in_first_visible_frame_of_the_slide_buys_twice",
		# 0.3.5 item 9 (written from game/specs/0.3.5-juice-pass.md before the code; test_confetti.gd, helpers in test_helpers_18.gd): victory confetti (T9.1)
		"t_victory_confetti_burst_in_overlay_frame_same_timing_as_juice_off_and_gate_held_twice",
		# regressions for the uncommitted fixes of 12/5 (test_economy.gd, test_sounds.gd, test_centrifuge.gd)
		"t_freed_farm_scene_leaves_no_economy_connection_twice", "t_dev_play_next_skips_min_gap_while_plain_play_drops_the_second_twice",
		"t_scrape_overflow_fills_bucket_then_pile_gets_the_rest_twice",
		# play-test 12/6 (0.3.5): glyphs under PressVisual (test_ui_press.gd), bees jumping across the rack in the zoom (test_economy.gd)
		"t_press_visual_draws_below_every_button_glyph_child_twice", "t_zoom_avoid_pushes_bee_to_its_targets_side_not_nearest_edge",
		# play-test 12/6 rows 6 and 7 (test_centrifuge.gd): the fork follows a press while the comb is inactive; the melt fill tracks held spin time
		"t_melt_fill_tracks_held_spin_time_at_every_gearing_level_twice", "t_fork_follows_finger_while_comb_inactive_and_release_returns_it_twice",
		# play-test 12/6 round 2 rows 5b, 7b, 13 (test_economy.gd, test_centrifuge.gd)
		"t_zoom_home_outside_rack_keeps_bee_at_home_and_covered_home_hides_bees_twice", "t_heap_volume_falls_in_step_with_melt_fraction_twice",
		"t_pour_stream_only_while_filling_and_bucket_drops_with_jar_twice", "t_centrifuge_raise_lifts_spigot_and_keeps_jar_on_ground_twice",
		# final UI polish 12/6 (test_ui_press.gd): the HUD follows the window shape at four sizes; 12 px padding on tabs, rows and the quick-buy Buy button
		"t_hud_stays_inside_16px_margin_without_overlap_and_sheets_fit_at_four_window_sizes", "t_shop_tabs_rows_and_quickbuy_button_keep_12px_of_padding_at_720x1280",
		# 0.3.6 item 11 (written from game/specs/0.3.6-after-final-polish.md before the code; test_patch_number.gd, helpers in test_helpers_19.gd): the patch number on the Plant patch tile (T11.1)
		"t_patch_number_shop_row_is_owned_plus_one_and_max_at_max_after_a_buy_twice", "t_patch_number_quickbuy_bar_is_owned_plus_one_and_follows_each_buy_twice",
		# 0.3.6 item 2 (written from game/specs/0.3.6-after-final-polish.md before the code; test_fork_icon.gd, helpers in test_helpers_20.gd): the Heated Fork icon's ellipse sits on the tines (T2.1)
		"t_fork_icon_ring_centre_on_tines_footprint_at_levels_1_mid_max_twice",
		# 0.3.6 item 10 (written from game/specs/0.3.6-after-final-polish.md before the code; test_delivery.gd): Faster Delivery level 5, spoiler and ram bar (T10.1)
		"t_delivery5_economy_max_level_is_config_and_five", "t_delivery5_groups_shown_level5_only_at_max_and_levels_below_unchanged",
		"t_delivery5_trip_seconds_at_max_level_follows_the_rule",
		# 0.3.6 item 8 (written from game/specs/0.3.6-after-final-polish.md before the code; test_swarm_icon.gd): per-level Swarm icons (T8.1)
		"t_swarm_icon_path_is_swarm_n_of_the_level_buy_gives_and_file_exists_twice",
		# 0.3.6 item 9 (written from game/specs/0.3.6-after-final-polish.md before the code; test_flight_icon.gd): per-level Flight Endurance icons (T9.1)
		"t_flight_icon_path_is_flight_n_of_the_level_buy_gives_and_file_exists_twice",
		# 0.3.6 item 3 (written from game/specs/0.3.6-after-final-polish.md before the code; test_mutation_finds.gd): the fixed Settings mutation and every find exists (T3.1)
		"t_settings_choice_never_saved_mutation_matches_the_current_save_line_and_is_expected_caught", "t_every_mutation_find_occurs_exactly_once_in_its_file",
		# 0.4 items 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13 (written from game/specs/0.4-full-automation.md before the code; test_longfork.gd and test_save.gd, helpers in test_helpers_21.gd): the Long Fork (T1.1) and save and load (T10.1)
		"t_long_fork_cost_gate_and_buy_at_heated_fork_level_twice", "t_long_fork_stroke_first_to_last_column_leaves_no_capped_cell_only_when_owned_twice",
		"t_long_head_visible_and_head_hidden_only_while_owned_twice",
		"t_save_full_farm_roundtrip_equal_on_every_saved_field_twice", "t_save_batch_in_progress_loads_as_full_bucket_with_same_unbottled_jars_twice",
		"t_save_away_truck_loads_home_with_its_money_credited_twice", "t_save_missing_garbage_and_newer_version_each_start_a_new_farm_twice",
		"t_dev_plus_one_deep_frame_free_raises_level_capped_twice", "t_dev_plus_one_artisanal_free_raises_level_capped_twice",
		"t_dev_plus_one_overflow_free_raises_level_capped_twice", "t_dev_save_now_writes_and_delete_save_removes_the_file_twice",
		"t_dev_away_one_hour_counts_3600_seconds_and_shows_welcome_back_twice",
		"t_save_disabled_writes_no_file_and_reads_none_twice","t_save_on_app_pause_writes_the_file_twice",
		# post-final play-test row 20 (0.3.5; test_loadloop.gd): the pile reloads the bucket after every spin at 5x
		"t_row20_pile_reloads_bucket_after_every_spin_at_speed", "t_row20_back_while_reloaded_lid_lands_leaves_no_live_crank_and_spin_returns",
		# 0.3.6 item 6 (written from game/specs/0.3.6-after-final-polish.md before the code; test_spigot_levels.gd, helpers in test_helpers_22.gd): Spigot Flow outlets (T6.1, T6.2, T6.3)
		"t_spigot_group_shown_by_level_max_level_three_twice", "t_spigot_rounds_by_level_each_round_one_time_done_once_leftover_twice",
		"t_spigot_outlets_centre_first_jar_under_nozzle_one_stream_each_twice",
	]
	var only: String = OS.get_environment("CB_ONLY")   # a comma list of test names: run just those (the broken-copy runs use it); empty = all
	if only != "":
		var keep: Array[String] = []
		var unknown: bool = false
		for raw in only.split(",", false):   # plan-fast-tests R2 (L59): a name not in the list can no longer "pass" as RAN 0 of 0
			var n: String = raw.strip_edges()
			if tests.has(n):
				keep.append(n)
			elif n.begins_with("t_probe_") and has_method(n):   # probes (test_probes.gd) are run by name only
				keep.append(n)
			else:
				print("UNKNOWN ", n)
				unknown = true
		if unknown:
			quit(1)
			return
		tests = keep
		print("CB_ONLY: running ", tests.size(), " test(s): ", tests)
	_selfcheck()
	_backup_user_cfg()
	# the equivalent of the Dev panel's "Reset to defaults": a stale user://dev_config.tres (backed up above, and removed) must not skew the run
	print("Dev config: a user://dev_config.tres was ", "FOUND (backed up, removed for the run, restored at the end)" if _user_cfg_existed else "not present", "; the live config is reset to default_config.tres")
	FarmInput.reset_dev_config()
	_apply_config_overrides()
	var sc: String = OS.get_environment("CB_TIME_SCALE")
	_run_scale = maxf(float(sc), 0.01) if sc != "" else 1.0
	print("Test speed: CB_TIME_SCALE x", _run_scale, " (tests in X1_TESTS run at x1: ", X1_TESTS.size(), ")")
	if OS.get_environment("CB_SKIP_X1") == "1":   # designer, 2026-11-06: real-time checks are played by hand; routine runs skip them
		var rt: Array[String] = []
		for t in tests:
			if not X1_TESTS.has(t):
				rt.append(t)
		tests = rt
		print("CB_SKIP_X1: the ", X1_TESTS.size(), " real-time tests are skipped (played by the designer)")
	process_frame.connect(_clk_tick)
	var ran: int = 0
	for t in tests:
		_wall_clock = X1_TESTS.has(t)
		_clk_tick()
		Engine.time_scale = 1.0 if _wall_clock else _run_scale
		var t_start: int = Time.get_ticks_msec()
		_eco_reset()
		_cur_ok = true
		_cur_msgs.clear()
		_checks = 0
		_finished = false
		var t0: int = Time.get_ticks_msec()
		await call(t)
		var ms: int = Time.get_ticks_msec() - t0
		if not _finished:
			_cur_ok = false
			_cur_msgs.append("test stopped before its final line (script error or missing method; see the engine error above)")
		if _checks == 0:
			_cur_ok = false
			_cur_msgs.append("test made no checks")
		_cleanup()
		ran += 1
		print("TIME  ", t, "  ", Time.get_ticks_msec() - t_start, " ms wall")
		if _cur_ok:
			_passed += 1
			print("PASS  ", t, "  (", _checks, " checks, ", ms, " ms)")
		else:
			_failed += 1
			print("FAIL  ", t, "  ", " | ".join(_cur_msgs), "  (", ms, " ms)")
	_restore_user_cfg()
	print("---- %d passed, %d failed" % [_passed, _failed])
	print("RAN %d of %d" % [ran, tests.size()])
	quit(1 if (_failed > 0 or ran != tests.size()) else 0)
