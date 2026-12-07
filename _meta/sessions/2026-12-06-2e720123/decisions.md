---
session: 2e720123-8ae8-4331-88e7-b4f24c4c3296
dates: 2026-12-01 to 2026-12-06
transcript: session.jsonl (this folder, gitignored)
description: 12/1 to 12/6 in one log (56 sessions exported together on 12/6): 0.3.3 and 0.3.4 runs closed, 0.3.5 juice pass, bee and preview picks, the 0.3.5 play-test and the final ship
---
# Decisions: 12/1 to 12/6 (logged in session 2e720123 on 2026-12-06)

Paths are from the repository root. "Designer" is the user. Decisions about a single proposal or draft live in that file's `decided:` / `decision:` frontmatter (the ledger); this log holds the process and architecture decisions that have no file of their own.

The sessions from 12/1 to 12/6 were exported together on 12/6 and had no decision log, so this one covers them all. The sources are the commits named in each entry and `_meta/memory/session-handoff.md`. Where a decision first appears in a commit, that commit's date is used.

Format (parsed by `_tools/decision_page.py`): one `### D<n> · <YYYY-MM-DD> · <Topic> · <Title>` heading per decision, then `- Label: text` bullets (`Decided`, `Why`, `Rejected`, `Files`, or any other label); `## Still open` lists what the designer still has to decide.

## Decisions

### D322 · 2026-12-01 · Game build · Sound effects picked by rounds of audition cuts
- Decided: `_tools/sfx_cuts.py` measures each candidate clip and renders short audition cuts. Each cut goes on Design Votes, and the voted cuts are rendered once into the game from the recipes in `sfx_recipes_game.json`. Seven rounds picked the bee hum (A+B), the crank (an empty antique grinder, with base loop r7 D), the truck start, pull-away and drive-off, and two thumps. The honey pour stays a placeholder.
- Why: the designer judged by ear; raw downloads were too long or too coarse.
- Files: `_tools/sfx_cuts.py`, `game/assets/audio/sfx/`, commits `515712e`..`5fe9e67`, `780f9c8`

### D323 · 2026-12-02 · Records & deliverables · Audio in git keeps only picked sources
- Decided: git keeps only the picked audio sources and their metadata. The 1 MB download cap is dropped.
- Files: commit `7831a3d`

### D324 · 2026-12-02 · Game build · 0.3.4 audio and 0.3.5 juice specs approved
- Decided: the designer approved the 0.3.4 audio spec (after items 1, 3, 4 and 5 were revised for the voted cuts) and the 0.3.5 juice spec. Both were built with `goal_agent.py`.
- Files: `game/specs/`, commits `f3aa66d`, `ca53510`

### D325 · 2026-12-02 · Pipeline design · 0.3.3 hand fixes the designer chose
- Decided: in the C28 pop check, samples before t = 0.01 s are skipped and the 0.012 limit is kept (option B). The fork flies out of and back into the Harvest circle with no uncapping in flight (item 13 kept). The test swipe becomes one eased zig-zag stroke over all rows. When a frame empties mid-press, the fork stays out (12/3).
- Files: commits `463a3f8`, `4987a3d`, `3463946`, `8967e54`

### D326 · 2026-12-02 · Records & deliverables · Evidence lines and final date
- Decided: any "I checked or did X" claim cites the exact file and line, and the commits, in its row or blackboard. The course final moved to 12/6.
- Files: `_meta/memory/link-evidence-lines.md`, `_meta/memory/course-milestones.md`, commit `6f41f1f`

### D327 · 2026-12-03 · Workspace & agents · The generalize package targets any agent
- Decided: the extracted workspace kit is a core plus a git-hook floor plus thin adapters for each tool. It is parked until after the 12/6 final.
- Files: `_meta/drafts/generalize/`, commit `9476581`

### D328 · 2026-12-03 · Pipeline design · 0.3.4 audio run closed by the designer
- Decided: the full suite was green, and C1-C3 were left open only by the L63 scan gap, so the designer closed the run. godot_run counts an exit leak as noise only when every named leak is audio. The missing-track warning that the spec allows is also noise.
- Files: `_tools/godot_run.py`, commits `26013f5`, `36854f4`, `4d5b08e`

### D329 · 2026-12-03 · Game build · Open UI questions settled
- Decided: UI_DESIGN rule 6 (no words on icons) wins over rule 2, and the new rule 12 keeps the Habitat bar. The clean-cut bonus is dropped from GDD §3 Tree B. README TBD boxes were fixed. The Dev ▶ button ignores min_gap, and bucket overfill goes to the pile.
- Files: `UI_DESIGN.md`, `GDD.md`, `README.md`, commit `41c7319`

### D330 · 2026-12-03 · Game build · Web frame-rate fix round (C17)
- Decided: shaders warm up behind the web loader, and per-frame work in the Shop, quick-buy bar and farm labels is cut. The throttled Shop went from 41.7 to 80.7 FPS, and the first-swipe freeze is gone.
- Files: `game/reports/builds/0.3.3/report.md`, commits `0166183`, `1069fb6`, `e14b498`

### D331 · 2026-12-04 · Game build · Fork circle sits 40 px higher in the zoom
- Decided: Design Votes for the fork circle's height: A (-40) yes, B maybe, C and D no. `harvest_zoom_offset` is -40 and live in Dev.
- Files: `game/reports/votes/fork-zoom-height/decisions.json`, commits `aba47e5`, `57f410b`

### D332 · 2026-12-04 · Records & deliverables · Design Votes goes local
- Decided: the Design Votes page is served locally by `_tools/votes_server.py` from mirror files (`compare_page.py add` adds sections). The old online artifact becomes read-only history, and a guard refuses to publish votes or variants pages.
- Why: image and audio size limits, and votes are read from files.
- Files: `_tools/votes_server.py`, `_tools/compare_page.py`, `_meta/memory/ab-comparison-page.md`, commits `3985d76`, `9826ea4`, `9ef3df9`

### D333 · 2026-12-04 · Workspace & agents · Model shots take camera options; recombination by recipe
- Decided: `model_shots.py` takes `--cam-pitch`, `--cam-yaw`, `--iso`, `--rot` and `--offset`. Models stand level and the shot sets the view. Rounds that recombine the designer's maybes use `compose_variant.py` recipes; Milo is called only for new shapes.
- Files: `_tools/model_shots.py`, `_tools/compose_variant.py`, `_meta/memory/compose-variants.md`, commits `e7721ea`, `f6816e4`

### D334 · 2026-12-04 · Game build · Bee model and Auto-Sell preview picked
- Decided: the bee is r12-c, promoted as `props/bee.tscn` with 3-band and 5-band versions (wing pivots for flapping). The Auto-Sell preview is r6-b. The farm bees use the picked bee for the final (12/5), and dancing legs come later. Swarm r4-c and Flight r2-a previews were picked on 12/5. Bee variants not picked are kept for future gene upgrades.
- Files: `game/scenes/props/bee.tscn`, `game/scenes/props/previews/`, `_meta/memory/bee-model.md`, commits `3ad5bb5`, `dc9bdb0`, `14bcd25`

### D335 · 2026-12-04 · Pipeline design · Goal runs survive kills and budget skips (L69, L70)
- Decided: mutations skipped for budget are rerun in the same step. A killed run commits its unchanged work instead of holding it. Bare goal marks count only from the version's first goal commit. The 0.3.5 run went to the designer's own terminal after Claude Code killed it three times on low RAM.
- Files: `_tools/goal_agent.py`, `_meta/learnings/`, commits `c0d95c1`, `7a2a7bb`, `cc7888e`, `e3f16f5`

### D336 · 2026-12-05 · Game build · Upgrade max levels and Spigot income applied
- Decided: the designer accepted Terry's proposals. Tool rows max out at 5 and bee rows go up to 10. Spigot Flow has 5 levels at -14% each, from $30 at x1.30. The Heated Fork keeps +100% reach per level.
- Files: `proposals/balance/upgrade-max-levels.md`, `proposals/balance/spigot-income-balance.md`, `GDD.md`, commit `0b14228`

### D337 · 2026-12-05 · Game build · Welcome screen matches the web loader
- Decided: the welcome overlay uses the loader's sky and ground split, an ink title and a gold Play button. The sizes are placeholders.
- Files: commit `e5a6e45`

### D338 · 2026-12-06 · Game build · 0.3.5 play-test: everything into the final
- Decided: every play-test note went into the final (`_meta/drafts/0.3.5/playtest-notes.md`):
  - sale money is held on the truck and paid when it returns, with a coin stack on the bed on the return leg;
  - the coin sound plays as the coins land;
  - the upgrade sound's pitch rises with the level;
  - the truck engine finishes starting before it drives off;
  - the fork reach is an ellipse (replacing the circle and box picks);
  - the centrifuge is raised on a placeholder stand.
- Sounds: the designer used the "maybe" votes for the final (bucket_land slime, paper panel open, book-flip panel close).
- Files: commits `36efb90`..`e5278cb`

### D339 · 2026-12-06 · Game build · Music by Jemmy Lafontaine, credited in Settings
- Decided: the designer's track by Jemmy Lafontaine is `main_theme.ogg`. The master WAV is gitignored and kept out of exports. The credit sits in Settings beside the music controls, and in the README's Special Thanks. Settings also gets volume sliders and bigger switches.
- Files: `game/scripts/settings_ui.gd`, `README.md`, `_meta/memory/music-credit.md`, commit `dcfd301`

### D340 · 2026-12-06 · Game build · Quick-buy bar and HUD icons on theme
- Decided: the quick-buy bar shows a one-line short effect ("+10 % Vitesse" in French) with the upgrade name above the preview. The Journal and Shop buttons become gold circles with a bee and a market stall, as in the UI mockup.
- Files: `content/ui-labels.md`, `game/scripts/quick_buy_ui.gd`, `game/scripts/hud_glyph.gd`, commit `a435e53`

### D341 · 2026-12-06 · Game build · Readable Settings, jars ride the truck, coins land on the icon
- Decided: Settings labels are cream on the dark sheet, and a WCAG 4.5:1 contrast test covers every sheet label. Sold jars stay on the truck bed until the return leg. Sale coins fly to the coin icon.
- Files: commit `7d855f0`

### D342 · 2026-12-06 · Game build · Final UI polish: re-layout on resize, padding
- Decided: the UI re-places itself when the window changes size (designer's pick over letterboxing). Shop tabs are 28 px, sized to their word with 12 px padding (designer's pick over 32 px). The Shop sheet top moves from 168 to 120, so the Hive tab fits with no scrolling. The Tools circle and the second stop also follow the window size.
- Files: `game/scripts/ui_pad.gd`, `game/scripts/shop_ui.gd`, `game/scripts/main.gd`, commits `f2f8e57`, `236026d`

### D343 · 2026-12-06 · Game build · No hover change on the selected Shop tab
- Decided: the designer first deferred it as TBD, then picked it for the deadline's last hour. The selected tab keeps its pressed look under the mouse.
- Files: commit `f66bcaf`

### D344 · 2026-12-06 · Records & deliverables · Grader feedback logged; final shipped as 0.3.5
- Decided: the A5 and A7 grader feedback is logged in MILESTONES. Tag 0.3.5 moved to `f66bcaf`, and main and the tag were pushed (designer's pick: tag, push, itch). The designer uploads the web zip on itch's page.
- Files: `MILESTONES.md`, commits `a146408`, `f66bcaf`

## Still open

- Upload `game/builds/chill-bee-game-0.3.5-web.zip` to itch and resubmit the demo link (designer).
- After the final:
  - coin size vs the preview;
  - Heated Fork icon ellipse a bit left of the tines;
  - mutations.json "choice is never saved" line check;
  - placeholders to confirm at play-test (Shop sheet top 120, quick-buy bar, Habitat bar, bubble sizes, centrifuge raise 0.3 and stand, welcome sizes, minutes to victory).
- First zoom at wide windows keeps the 9:16 composition (hive right of centre); centre it only if the designer asks.
- Planner jobs: the parse/lint gate and the rest of trace-analysis items 1-3; the A6 grader's two style-loop steps (D318); L63/L57/L66/L67 goal-scan fixes.
- Restore the replay probe tests after re-recording the drag fixture; exit leak in about 1 of 3 headless starts (audio).
- Run the generalize extract prompt in a fresh session (D327).
- [[pending-approvals]]; `proposals/design/roadmap.md` acceptance; drafts never reviewed (`research/hive-harvest-equipment.md`, `research/web-loading-screen.md`, `audio/sfx-harvest-loop.md`, `content/onboarding-regression.md`).
- Spigot look per level (lvl 1-3 grows, lvl 4 dual, lvl 5 branching) for Milo and Design Votes; Terry measures η in 0.4.
- Godot 4.7.2 upgrade after the final.
