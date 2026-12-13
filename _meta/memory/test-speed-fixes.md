---
name: test-speed-fixes
description: Test speed rules - checkpoint = godot_run all --time-scale 6 --shards 4 + the 11 former X1 names once at x1 (2026-11-28); after a hand fix only start + unit --only/--changed at x6; py_tests.py for Python
metadata:
  node_type: memory
  type: project
  originSessionId: 4297b6fb-4f37-489e-a81b-e6e820fcf5da
  modified: 2026-12-08T06:29:54.682Z
---

On 2026-11-05 the designer found test runs slow and Quinn's latest revision took over an hour, most of it waiting on `_tools/mutate.py`. The tests do NOT read .md files (only comments name the specs); values already come from `scripts/default_config.tres`. The time is real-time gameplay: animations, 3 s/jar bottling, `_until` timeouts up to 40 s.

On 2026-11-05/06 the designer ("I do not want to wait an hour for tests") got time_scale, per-test runs and `mutate.py` running only its `expect` tests; Quinn writes tests, Rex runs them.

**2026-11-08, missed:** the orchestrator sent Rex plain `godot_run.py unit start` three times (15 min each) instead of the fast run. Every Rex brief names the speed flags: `godot_run.py unit --only <tests> --time-scale 6` while iterating. **2026-11-17:** flags, not `CB_*=` shell prefixes: the prefixes made Claude Code permission warnings (laptop) and the shell blocked them for Quinn in 0.1.4; the flags set the same env vars inside godot_run.py.

**2026-11-23, missed again (designer: "not the first time you don't follow the rule"):** during the 0.3.1 run the orchestrator sent Rex the full `unit` (8½ min) plus `play` after every small hand fix, six times or more, about an hour of waiting. Rule, no exceptions: after a hand fix, Rex runs `start` plus `unit --only <the failing or touched tests> --time-scale 6` and nothing else. Look up the real test names first (grep `func t_` in game/tests; a name that matches nothing runs 0 tests). Full suites only at a checkpoint the designer is waiting on, or leave them to goal_agent's end-of-run suite. Never add a "fallback: run everything" line to a Rex brief.

**2026-11-28, plan-fast-tests (`_meta/drafts/0.3.2/plan-fast-tests.md`) supersedes the checkpoint command above:** `X1_TESTS` is empty (tests wait in game time), so `--skip-x1` is gone. Checkpoint (Rex): `python -I _tools/godot_run.py all --time-scale 6 --shards 4` (~410 unit tests; 413/413 in the 12/6 run), plus once at `--time-scale 1`: `unit --only t_speed_jar_cycle,t_speed_lid_lift,t_speed_cell_flight,t_speed_hotkeys,t_speed_tag,t_speed_reset,t_camera_pan_follows_time_scale,t_dev_actions,t_pop_tween_unchanged,t_jar_fills_then_lid,t_lid_close_never_clips_hive` (the two `t_replay_*` tests are set aside as `t_probe_replay_*` since 12/1 until the fixture is re-recorded). After a hand fix: `start` + `unit --only <names> --time-scale 6`, or `unit --changed --time-scale 6`. Python tests: `python -I _tools/py_tests.py` (parallel). Mutations: `mutate.py --tests <names> --budget 300`.

**Why:** agent runs block on the tests; see [[cost-rules]] (godot_run/mutate were cost cuts).
**How to apply:** every Rex brief carries the 11/23 and 11/28 commands above, with real test names; never plain `unit` or `all` without the flags.
