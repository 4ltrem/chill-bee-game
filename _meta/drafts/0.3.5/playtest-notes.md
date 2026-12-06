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
| 7b | (build 29ced59) Honey still off: "the fullness curve is off"; designer picked "match the combs" | bug | cells shrink by scale (1 - melt) so the heap's volume drops as (1 - melt)^3 while the honey rises linearly (centrifuge.gd `_update_heap`) |
| 13 | Pouring into the jar looks off: no pour stream, bucket level not in step with the jar, jar too close to the spigot to see honey pour | bug/change | `_fill_fraction` centrifuge.gd:772, `_update_spigot_jar` :777 |
| 13c | Designer: "raise the centrifuge" for a visible pour gap (jar stays on the ground; spigot_jar_drop set 0.03 so the jar rests on the ground) | change | next: centrifuge raise tunable + placeholder stand, after Rex's run of the round-2 fixes |
| 14 | The truck starts moving before its engine-start sound is done | bug | truck_start.ogg is 1.6 s; truck moves at `departed` (truck.gd ~:147), drive_off sound at sfx_drive_off_delay 1.0 (game_config.gd:164); Patricia: truck_engine_start_seconds 1.6 |
| 15 | Heated Fork preview icon: the reach box is drawn wrong; it should be centred on the tines and face the camera | bug | uncap_fork.gd `_place_reach_box_alone` (~:107) lays it flat in the fork's local x/z at y 0.02 (the icon `game/assets/icons/upgrades/heated_fork_3.png` shows it as a strip off to the lower left); icons from snap rows heated_fork_1..5 (`_tools/snap_recipes.json:21-25`) |
| 15b | Designer 12/6: the reach becomes a CIRCLE, rule too (replaces the 12/1 box pick): uncap = cells under a circle centred on the tines; the drawn circle (game + icons, facing the camera in icons) is exactly what uncaps | change | honeycomb.gd uncap_box/uncap_footprint (:516-567), uncap_fork.gd ReachRing; 0.3.3 item 15/19 tests; spec/GDD wording to check |
| 15c | (build 1d6cbff) Circle scraping area too small, does not cover the tines; designer: an ELLIPSE instead | change | circle r = half the tines' width (honeycomb.gd uncap_circle); icon heated_fork_3.png shows a small disc at the tines' tip |
| 10/11 pick | Votes 12/6 (mirror `game/reports/votes/design-votes-db/votes/{squelch,panopen,panclose}-*.json`): no yes; designer "use the maybes" for the final: bucket_land = B_oga-slime-12.ogg, panel_open = C_luckius-paper-sound-1-trim.wav, panel_close = C_oga-book-flip-8-trim.wav (`game/assets/audio/sfx/candidates-12-6/`); better round after the final optional | decision | |
| 16 | (build after 7dfb828) Coin stack shows right after Sell; it should appear only on the return leg. Truck return sound should start faint and grow louder as it comes back. Coin stack should reuse the coins from the accepted Auto-Sell preview (`game/scenes/props/previews/auto_sell.tscn:140-160`, Pose/Coins Coin1-5) | change | truck.gd coins_shown, sfx truck_arrive |
| 17 | Web build (2151852) works in the browser, but the UI is misaligned when the window's aspect ratio differs from 720x1280 | bug, AFTER the final (designer) | check project.godot stretch mode/aspect and the UI anchors |
| 5b | (build 29ced59) Bees still blocked on the hive's right | bug | diagnosed by main session: avoid rect = every hive mesh incl. the open lid (main.gd:535); bee home = Hive origin (hive.tscn:37, group bee_home) inside it, so homebound bees pile on the rect edge |
| 5 | Bees move oddly in the first zoom, as if they cannot enter the hive from the right side | bug | `bees.gd` flight paths in the hive zoom |
