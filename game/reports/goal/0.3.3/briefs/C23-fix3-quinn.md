Goal agent run `0.3.3`, fix round 3 for goal C23 of `game/specs/0.3.3-playtest-fixes.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Bob put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    start     1 errors  (godot exit 1 (1 is normal here), 4 noise lines dropped)  game/reports/_runs/20261202-022933/start.log
FAIL    unit      no total line  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261202-022933/unit.log
    SCRIPT ERROR: Parse Error: Could not resolve super class inheritance from "res://tests/test_zoom_hint.gd".
    ERROR: Failed to load script "res://tests/run_tests.gd" with error "Parse error".
FAIL    play      245 passed, 1 failed  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261202-022933/play.log
    FAIL  round 1 batch 1: floor(jars + carried leftover) = 3 jars bottled (expected 3, got 2)
FAIL    snapshot  11 passed, 1 failed  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261202-022933/snapshot.log
    FAIL  the Mesh scale follows 1.3 -> 1 over 0.18 s with a back-out ease at every sample (worst 0.0123)

Bob (last round):
I changed nothing: none of the five failures traces to `scenes/` or `materials/`. `main.tscn` already has `PopupLayer` at layer 60, with `ShopPanel`, `SummaryModal`, `JournalPanel` and `SettingsPanel` under it. The Welcome and Victory overlays are at layer 60 too.

- **start (1 error):** the dummy-renderer `mesh_get_surface_count` null-mesh error. It doesn't name a scene node, so `diag needed`: print which MeshInstance3D has a null mesh at load.
- **gear hidden under Shop:** `scripts/main.gd:200-203` sets the gear's visibility in `_process` from `any_panel_open()`. That function is at lines 557-567. Patricia's folder.
- **hint bubble overlaps the toast place:** `hint.gd` puts the bubble at (64,148), 640×160, over the `PhaseToast` rect at y 200-300. It ignores the scene's `HintBubble` offset (top 330), so this is Patricia's placement logic.
- **play, jars bottled:** a leftover-carry rounding bug in a script. Patricia's folder.
- **snapshot, Mesh scale ease and size curve:** a tween timing or ease issue in a script. Patricia's folder.

No STYLE_GUIDE minimums needed raising, and I made no placeholder changes.

Spec text:
23. **Popups and menus always draw over the HUD** (designer, 2026-11-30, 0.3.2 play-test: "if the centrifuge is full and a load is sold the dev and centrifuge icons are on top of the summary screen, the fork icon is below, so any popup screen or menu should always go on top"; shot `game/reports/playtest-0.3.2/shot-195436.png`). Today, when a load is sold with the centrifuge full, the Dev button and the centrifuge's icon draw over `SummaryModal` (the icon covers "Prix du pot"), while `ForkIcon` draws under it. After this change every popup, sheet and menu (`SummaryModal`, `ShopPanel`, `JournalPanel`, `SettingsPanel`, `WelcomeOverlay`, `VictoryOverlay`, the Dev panel) draws over every HUD icon and label, including the Dev button, the centrifuge and Harvest icons, `ForkIcon`, the count labels and the quick-buy bar, in both the farm view and the zooms. **How (designer, 2026-12-02):** one shared CanvasLayer `PopupLayer` at `layer = 60`, above the Dev button's layer 50 and below the Dev panel's 100 and the UI-bounds overlay's 99: Patricia and Bob move `SummaryModal`, `ShopPanel`, `JournalPanel` and `SettingsPanel` under it and set `WelcomeOverlay` (today layer 10 in `main.tscn`) and `VictoryOverlay` (today 9) to layer 60 too; no HUD control stays on a layer at or above 60. The Shop's hiding of the Dev button (`shop_ui.gd:129`) may stay. Quinn's test opens each one with the centrifuge full and checks that no HUD control's rect over it draws above it.

Reply in at most 150 words.