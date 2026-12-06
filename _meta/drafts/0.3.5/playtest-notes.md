# 0.3.5 play-test notes (designer, 2026-12-06)

Build: `game/builds/windows/ChillBeeGame.exe` from 0b14228.

| # | Note (designer) | Kind | Lead |
|---|---|---|---|
| 1 | Settings icon is invisible / not there | bug | `ui_press.gd` `_mirror` adds PressVisual as the LAST child of a plain Button, so its gold box draws over the Node2D `SettingsGlyph` (main.tscn:1181); shot `game/reports/builds/0.3.5/ui/1-farm-start.png` shows the empty gold circle |
| 2 | The X that closes the Settings menu is invisible / not there | bug | SettingsCloseButton (main.tscn:1453) is a text button "Close" (journal.csv:82), mirrored by PressVisual's TextMirror; cause not yet confirmed |
| 2b | Back and X buttons have no glyphs | bug | likely the same PressVisual cause as row 1; sent to Patricia |
| 3 | Money is added the instant Sell is pressed, hidden behind the sell summary; money should arrive when the truck is back, and be visible in the truck | change | keep: coins jumping to the coin counter (designer likes it) |
| 4 | Add a coin icon by the money counter, like the Habitat bar's flower icon | change | UI_DESIGN.md (Habitat pill flower) |
| 6 | The fork seems frozen and cannot move while a frame goes up or down | bug | fork drag blocked during the frame rise/lower tween? not yet read |
| 5 | Bees move oddly in the first zoom, as if they cannot enter the hive from the right side | bug | `bees.gd` flight paths in the hive zoom |
