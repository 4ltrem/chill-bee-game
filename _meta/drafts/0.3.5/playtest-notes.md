# 0.3.5 play-test notes (designer, 2026-12-06)

Build: `game/builds/windows/ChillBeeGame.exe` from 0b14228.

| # | Note (designer) | Kind | Lead |
|---|---|---|---|
| 1 | Settings icon is invisible / not there | bug | `ui_press.gd` `_mirror` adds PressVisual as the LAST child of a plain Button, so its gold box draws over the Node2D `SettingsGlyph` (main.tscn:1181); shot `game/reports/builds/0.3.5/ui/1-farm-start.png` shows the empty gold circle |
| 2 | The X on the Shop and Tools sheets is invisible (designer corrected: Settings Close is fine) | bug, FIXED 36efb90 | Shop/Tools share one sheet (shop_ui.gd:196); its runtime X strokes drew under PressVisual, same cause as row 1; shot `game/reports/builds/0.3.5/ui/1c-shop-open.png` shows the X |
| 2b | Back and X buttons have no glyphs | bug | likely the same PressVisual cause as row 1; sent to Patricia |
| 3 | Money is added the instant Sell is pressed, hidden behind the sell summary; money should arrive when the truck is back, and be visible in the truck | change | keep: coins jumping to the coin counter (designer likes it) |
| 4 | Add a coin icon by the money counter, like the Habitat bar's flower icon | change | UI_DESIGN.md (Habitat pill flower) |
| 6 | The fork seems frozen and cannot move while a frame goes up or down | bug | fork drag blocked during the frame rise/lower tween? not yet read |
| 7 | The honey rising in the centrifuge as the combs melt is not in step with how long the spin takes | bug | fill level vs spin time; not yet read |
| 8 | Did not hear the money-collecting sound | bug/change | `sale_coins` plays on truck `sold` (sfx_player.gd:513, truck.gd:141), the Sell tap, same moment as `truck_start` (:517), so likely masked; goes with row 3: play it as the coins land on the counter |
| 9 | The truck makes no sound when it drives back to the farm | missing | only `truck_start` and `truck_drive_off` exist (game_config.gd:259-260); truck.gd:188 emits `returned` with no sound hooked; needs a sound pick (Design Votes) or a reuse of drive_off |
| 10 | Dislikes the sound of combs going into the centrifuge; wants a squelchy, thumpy sound | audio pick | likely `bucket_land` (game_config.gd sounds table, one .wav, no jitter); new candidates → Design Votes |
| 11 | Dislikes the menu open and close sounds | audio pick | `panel_open.wav` / `panel_close.wav`; new candidates → Design Votes |
| 12 | The upgrade sound is the same every time | audio | `buy_upgrade.ogg`, one file, pitch_jitter 0.0; options: pitch rising with the level, jitter, or a folder of variants |
| 5 | Bees move oddly in the first zoom, as if they cannot enter the hive from the right side | bug | `bees.gd` flight paths in the hive zoom |
