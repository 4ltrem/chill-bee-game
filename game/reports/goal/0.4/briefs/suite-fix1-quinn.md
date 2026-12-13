Goal agent run `0.4` has built every goal of `game/specs/0.4-full-automation.md`, but the full suite (`godot_run.py all --time-scale 6 --skip-x1 --shards 4`) is red. Your folder: tests/. For each failing test, read the spec item it covers: if its expectation is one the spec's changes replaced (a stale test), update it and quote the spec line in a comment beside it; if the game breaks the spec, change nothing and list it as a finding (test, spec line, likely file). Do not commit. Do not run the suites: the goal agent runs them after you. You have 15 turns. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

FAIL    unit      440 passed, 2 failed  (godot exit 1, 20375 noise lines dropped)  game/reports/_runs/20261213-011648/unit.log
    FAIL  t_crate_fulls_fly_to_truck_on_return  exactly truck_capacity_jars (3) full jars flew from the crate onto the truck; diag: traces=21 loaded=3 crate=2 away=false shown0=5 extra=5 traces_seen_in_fulls=8 traces_seen_on_truck=5: expected 3
    FAIL  t_adv_toast_queued_with_each_panel_open_waits_or_is_seen_then_shows_full_time_hint_off_on_twice  hint false, ShopPanel step full time: the toast stayed for toast_seconds (3.72 of 4.00)  (25857 ms)
    ERROR: Parameter "m" is nulTIME  t_truck_home_loads_crate_without_trip  399 ms wall
    ERROR: Parameter "m" is nuTIME  t_dev_panel_when_on  407 ms wall
    ERROR: Parameter "m" is TIME  t_crate_fulls_fly_to_truck_on_return  1086 ms wall
    ERROR: Parameter "m" isTIME  t_camera_first_zoom_v7  952 ms wall
    ERROR: Parameter "m" iTIME  t_no_spin_after_pour_farm_view  1444 ms wall

Reply in at most 150 words.