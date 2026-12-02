---
author: orchestrator
type: plan
status: draft
description: Plan for _tools/sfx_cuts.py - measure the picked sound effects (loudness envelope, onsets, silences, loop seams) with ffmpeg, render the candidate cuts each vote note asks for (coin slices, faster patch digs, pitched-down pour, drive-off section, softer hint, loopable hum), and put them on Design Votes so the 0.3.4 audio spec takes measured, voted numbers
---
# Plan: SFX clip analysis and audition cuts (`sfx_cuts.py`)

## Goal and done

**Story.** As the designer, I want each picked sound measured and its candidate cuts rendered as files I can play on Design Votes, so that the 0.3.4 audio spec's slices, trims, speeds and pitches come from where the sound really is in the clip and from my ears, not from guessed placeholders.

**Why** (designer, 2026-12-01): "the slices and processing vary per sound; an analysis of the clips needs to be done to know where to sample". Picked in AskUserQuestion the same day: plan the tool first; decode with **ffmpeg**; render the cuts and add them to **Design Votes** before the spec takes any numbers.

**The vote notes each cut answers** (Design Votes db, `votes` collection, and `game/reports/votes/sfx-r1..r3/decisions.json`):

| Moment | Source file (under `audio/sfx-harvest-loop/`) | Designer's note | Cuts to render |
|---|---|---|---|
| `sale_coins` | `vote-r3/sale-coins/A_freesound-439221-bag-of-coins-drop.mp3` | "will need to cut this up and randomize which section plays but this is the closest to what I envision" | one slice per detected coin burst (onset to next quiet), up to 8 |
| `patch_plant` | `vote-r3/patch-plant/A_freesound-696531-potting-soil-trowel.mp3` | "needs to be adjusted, too slow" | the 2 densest dig sections, each at tempo 1.0 / 1.25 / 1.5 (pitch kept) and one at rate 1.3 (pitch raised): 8 cuts |
| `honey_pour` | `vote-r3/honey-pour/B_freesound-423488-slow-water-pour.mp3` | "try pitching and slowing down" | the steadiest pour section, at rate 0.85 / 0.7 / 0.6 (pitch and speed down together) |
| `truck_drive_off` | `vote-r2/truck-drive-off/A_bigsoundbank-0499-small-tractor.ogg` | "would need to be adjusted" | the pull-away section (level falling after the U-turn), 3-5 s, with a fade-out, at two levels |
| `hint_appear` | `vote-r2/hint-appear/C_opengameart-railkill-kalimba-two-notes.wav` | "close, can be used if adjusted" | head silence trimmed; softer (−6 dB), lower (rate 0.9), shorter tail (fade at the 2nd note's decay) |
| `bee_hum` | `vote-r2/bee-hum/A_bigsoundbank-0797-bumblebee-window-trim22s.mp3` | "would need to be faint" (round 1: loud near the hive, almost silent in farm view) | the steadiest 4-8 s with no window knocks, looped 3× for audition at −20 dB and −32 dB |
| `crank_loop`, `meadow_bed` | `crank-loop_clock-wind_tickloop-amp.wav`, `meadow-bed_spring-spring_birds-wind-ambient.ogg` | approved; loop points never listened to | the seam measured; a seam preview (the last 3 s, then the first 3 s from the suggested loop point) so the file stays under 1 MB (the meadow source alone is 1.88 MB) |
| the other 10 approved or picked one-shots | item 1's table in `game/specs/0.3.4-audio.md` | approved or picked as is | none: measured only (head/tail silence, peak, loudness) so the spec's starting volumes balance |

**Acceptance criteria**

1. `python -I _tools/sfx_cuts.py analyze FILE... --out DIR` decodes MP3, OGG and WAV through ffmpeg and writes `DIR/analysis.json`: per file the duration, sample rate used (mono 22,050 Hz), peak dBFS, integrated loudness (RMS dBFS over non-silent frames), head and tail silence (s), the 10 ms RMS envelope, onsets (s), quiet gaps (s), and for files marked loop the seam figures (level jump in dB and sample step at the wrap, and a suggested loop end at a zero crossing).
2. It writes one waveform SVG per file (`DIR/<stem>.svg`, envelope plus onset ticks and silence shading, light and dark readable) and `DIR/report.md` with one table row per file.
3. On a synthetic WAV with clicks at known times (made with the standard library in the test), onsets are found within ± 20 ms, head and tail silence within ± 20 ms, and no onset is reported in silence.
4. `python -I _tools/sfx_cuts.py render RECIPES.json --out DIR` renders each recipe cut with ffmpeg (start, length, fade in/out, tempo with pitch kept, rate change with pitch moved, gain, loop ×N) to OGG Vorbis, one folder per moment with lettered files (`A_<desc>.ogg` …, at most 9 per moment, compare_page's limit), plus `notes.json` per moment (`{file: line}`: the source, the cut's start and length, the processing in words), for `compare_page.py add --audio`, plus a waveform `<stem>.svg` of each rendered cut beside it (so `--audio-images` matches the cut cards by stem).
5. A rendered cut's duration equals its recipe length ÷ tempo (or ÷ rate) × `loop_times` within ± 30 ms (fades don't change the length), checked in the test on the synthetic WAV.
6. Recipes may name an analysis result instead of a number (`"start": "onset:3"`, 0-based, `"slices": "onsets"`, `"start": "after_head"`), so the coin slices follow the measured bursts; a recipe naming a missing onset stops with a clear error and renders nothing.
7. Without ffmpeg on the PATH (or `FFMPEG` env var), both commands stop with one line naming the install (`winget install ffmpeg`) and exit 2; the tests skip the ffmpeg cases with that message rather than fail.
8. `compare_page.py add --audio DIR PREFIX TITLE --audio-images SVG_DIR` shows each file's waveform SVG (by stem) above its player, inlined as a data URI; without the flag the page is byte-identical to today's.
9. The real run: the 18 files of the spec's item 1 table analysed (`audio/sfx-harvest-loop/analysis/`), the recipes of the table above written from that analysis (`_tools/sfx_recipes.json`), the cuts rendered (`audio/sfx-harvest-loop/cuts-r1/<moment>/`), and one Design Votes section per processed moment added and published (STOP for the designer's votes).

**Done when** criteria 1-8 pass their tests and breaking edits, 9 is published, the designer is told the page version, and `_tools/CONTEXT.md` lists the script.

**After the votes (not this plan):** the main session reads the votes, copies the voted cuts into `game/assets/audio/sfx/` (already processed, so the game only plays files; coin slices become `sale_coins_1..n.ogg` with a random pick), and revises `game/specs/0.3.4-audio.md` items 1, 3 and 4 (drop the runtime trim/pitch rows the files now carry; keep volumes and the bee hum's per-view levels in config).

## Read first

- `_meta/memory/session-handoff.md`: where 0.3.3 and audio stand.
- `game/specs/0.3.4-audio.md` (draft, not approved): item 1's file table is this plan's input list; items 3-4 are what the votes will replace.
- `audio/sfx-harvest-loop.md` lines 121-130 (round 1 verdicts), 205-215 (round 2), 271-320 (round 3): file rows, durations, licences (all CC0, so cutting and re-encoding is allowed).
- `game/reports/votes/sfx-r3/decisions.json`: `processing_for_audio_spec`.
- `_tools/compare_page.py`: `audio_card` 474-486 and `audio_section` 488-499 (the 9-file cap, `AUDIO_FILES`, `notes`), `cmd_add` 415-426 (writes `OUT.files.json` for the publish), the `--audio`/`--audio-notes` arguments 547-549 and where `main` turns them into sections (search `args.audio`). Copy `b64` (line 24) for the SVG data URI with `image/svg+xml`.
- `_tools/godot_path.py`: the env-var-then-PATH lookup pattern to copy for `ffmpeg_path()`.
- `_tools/test_shot_tools.py` lines 1-40: test file layout (docstring with the run command, `sys.path.insert`, `unittest`), standard library only.
- `_tools/snap_recipes.json`: the recipe-file style to follow for `sfx_recipes.json`.
- `_tools/CONTEXT.md`: add a row (area "Votes" or "Audio").
- Memories: [[ab-comparison-page]] (every asset choice is a section of the one Design Votes artifact, built by script), [[no-inline-python]], [[edit-lines-only]], [[repo-only]] (all outputs inside the repo), [[drafts-folder]].
- Publish: the Design Votes artifact https://claude.ai/artifact/17i3YsGsf9zD7NowGxtDSa; the page file is `game/reports/votes/design-votes.html` with `design-votes.html.files.json`; the last SFX publish was version 32. Read the artifact first (it may have newer votes) and publish with `files` from `OUT.files.json`.
- No learnings record names audio; L21 (`guard_shell.py`: run scripts by path, no `cd`, no inline code) applies.

**Design choices fixed here** (so the builder doesn't re-decide): decode for analysis with `ffmpeg -v error -i FILE -ac 1 -ar 22050 -f f32le -` read into `array('f')` (standard library; no numpy); the **seam** is measured on a second decode at the source's own rate and channels (`ffprobe` for both; `-f f32le` interleaved), the zero crossing taken on channel 0 and the step reported per channel, so the loop point is exact in the original file; envelope 10 ms RMS frames in dBFS, a frame of pure zeros floored at −120 dBFS (no log of 0); silence = below max(peak − 45 dB, −60 dBFS); onset = a frame whose RMS rises ≥ 9 dB over the minimum of the previous 50 ms and is ≥ 60 ms after the last onset; a "burst" for slices runs from an onset to the first frame 20 dB under that burst's peak (or the next onset), padded 10 ms before and 40 ms after; waveform as SVG (no Pillow, so the script runs with `-I`); render from the source file in this filter order: trim (`atrim=start=S:duration=L,asetpts=N/SR/TB`), then rate (`asetrate=SR*r,aresample=SR`, where SR is the **source's** sample rate from `ffprobe`, never a fixed 22050/44100), then `atempo` (chained for < 0.5 or > 2), then `volume`, then `afade` in/out, then for loop previews `aloop=loop=<loop_times − 1>:size=<cut length in samples at SR>` (the default size 0 loops nothing); the seam preview is two trims joined with `concat`; output `-c:a libvorbis -q:a 5`; fades default 5 ms in, 30 ms out so no cut clicks.

## Tasks

**Checkpoint 1** (three tasks in parallel: separate files).

- **T1 `_tools/sfx_cuts.py`** (general-purpose subagent). The `analyze` and `render` subcommands of criteria 1, 2, 4, 6, 7 with the design choices above (`analyze --loop PATH` marks a file for the seam figures, repeatable; `render` reads `--analysis DIR/analysis.json` to resolve `onset:N`, `after_head` and `slices`, and runs the analysis itself when it is not given); `ffmpeg_path()` like `godot_path.py`; functions importable for the test (`decode`, `envelope`, `onsets`, `silences`, `seam`, `bursts`, `resolve_recipe`, `ffmpeg_args`). Recipe format: `{"<moment>": {"source": PATH, "loop": bool, "cuts": [{"letter": "A", "desc": "...", "start": S|"onset:N"|"after_head", "length": S, "slices": "onsets" (optional; expands to one cut per burst, lettered A..), "tempo": T, "rate": R, "gain_db": G, "fade_out": S, "loop_times": N}]}}`. Pitfalls: Windows paths with spaces (pass args as a list, never a shell string); ffmpeg writes progress to stderr (use `-v error`); `atempo` accepts 0.5-2.0 only; keep all output under the repo ([[repo-only]]); no `print` of whole envelopes into the report (too big: `analysis.json` holds them). Proof: `python -I _tools/sfx_cuts.py analyze audio/sfx-harvest-loop/ui-tap_kenney_click_001.wav --out _meta/drafts/0.3.4/sfx-smoke` writes the three outputs.
- **T2 `_tools/test_sfx_cuts.py`** (general-purpose subagent, same message as T1 with T1's function names above). Builds 44,100 Hz WAVs with `wave` + `math` in a temp folder (44.1 kHz on purpose, so a rate filter that assumes 22,050 Hz fails): pure silence (zeros) to 0.50 s, clicks (5 ms 1 kHz bursts) at 0.50, 0.90, 1.40 s, zeros to 2.00 s; a stereo sine loop with a deliberate phase jump at the end. Expected: onsets 0.50 / 0.90 / 1.40, head silence 0.50, tail silence 0.595 (2.00 − 1.405). Tests: criterion 3 (onsets and silences ± 20 ms; none in silence), the seam test flags the jump and its suggested end sits on a zero crossing, criterion 5 (render durations ± 30 ms for plain, tempo 1.5, rate 0.7 and `loop_times` 3 cuts; probe the output by decoding it with the script's own `decode`), criterion 6 (0-based: `onset:1` resolves to 0.90 − 0.01; `onset:9` exits non-zero and writes nothing), criterion 7 (with `FFMPEG` pointing at a missing file and PATH cleared, exit 2 and the install line). ffmpeg cases skip with "ffmpeg not found: winget install ffmpeg" when absent. Proof: `python -I _tools/test_sfx_cuts.py`.
- **T3 `_tools/compare_page.py`** (general-purpose subagent). Criterion 8: `--audio-images` (append, one per `--audio`, like `--audio-notes`); `audio_section` takes `images=None` and passes the SVG path to `audio_card`, which puts `<figure><img src="data:image/svg+xml;base64,..." alt="waveform of <stem>"></figure>` above the `<audio>` when a matching `<stem>.svg` exists. Also add an `eyebrow` default that no longer says "Andrew" when images are given ("Sound cuts (measured) · all CC0"). Edit only these lines ([[edit-lines-only]]). Pitfall: the vote ids (`data-id`) must stay exactly as today so saved votes still match. Proof: an `add` run on a copy of `design-votes.html` in `_meta/drafts/0.3.4/` with and without the flag; without it the output is byte-identical to a run of the unchanged script (save that first).

**Checkpoint 2** (lead only, after checkpoint 1 is committed). ffmpeg is installed (Gyan.FFmpeg 9.1, winget, 2026-12-01; it needs a new shell for the PATH, and Git Bash can't run `winget` itself, use PowerShell).

- **T3b commit the earlier SFX vote work first** (it is uncommitted and T7 overwrites `design-votes.html.files.json`): stage by path `audio/sfx-harvest-loop.md audio/sfx-harvest-loop/vote-r2 audio/sfx-harvest-loop/vote-r3 game/reports/votes/sfx-r2 game/reports/votes/sfx-r3 game/reports/votes/design-votes.html.files.json game/reports/votes/design-votes-db/votes _meta/drafts/0.3.3/sfx-round2-section.txt _meta/drafts/0.3.3/sfx-round3-section.txt`, check `git diff --cached --stat` lists only those, commit "SFX vote rounds 2-3: files, notes, decisions".

- **T4 analyse** the 18 files of the spec's item 1 table: `python -I _tools/sfx_cuts.py analyze <18 paths> --loop crank-loop… meadow-bed… bee-hum… --out audio/sfx-harvest-loop/analysis`. Read `report.md` and the SVGs.
- **T5 recipes**: write `_tools/sfx_recipes.json` for the 8 processed moments from the table in Goal, using the measured onsets, quiet gaps and seams (e.g. coin slices = `"slices": "onsets"` over the burst region; the pour section = the longest run with envelope spread under 6 dB; the drive-off = from the frame where the level starts its last steady fall). Each moment ≤ 9 cuts. Write the reasoning per moment (which numbers came from where) into **Progress**.
- **T6 render**: `python -I _tools/sfx_cuts.py render _tools/sfx_recipes.json --out audio/sfx-harvest-loop/cuts-r1`; check each folder has its files and `notes.json`, every file under 1 MB.
- **T7 votes**: read the Design Votes artifact; `python -I _tools/compare_page.py add game/reports/votes/design-votes.html game/reports/votes/design-votes.html --h1 "..." --audio audio/sfx-harvest-loop/cuts-r1/<moment> sfxcut-<moment> "<Moment>: cuts" --audio-notes …/notes.json --audio-images audio/sfx-harvest-loop/cuts-r1/<moment>` (the cuts' own SVGs, criterion 4) once per moment in one command; publish to the same URL with `files` from `design-votes.html.files.json`; write `game/reports/votes/sfx-cuts-r1/notes.json` (what each section asks). STOP: tell the designer the version and the sections.

## Checkpoints

| # | Contains | Check (lead runs) | Expected |
|---|---|---|---|
| 1 | T1, T2, T3 | `python -I _tools/test_sfx_cuts.py`; T3's byte-identical diff; `python -I _tools/py_tests.py`; `python -I _tools/links.py`; `python -I _tools/consistency.py` | all OK (ffmpeg cases may skip if ffmpeg is not yet installed; they must pass once it is, before checkpoint 2's commit) |
| 2 | T4-T7 | the analysis folder has 18 rows in `report.md` and 18 SVGs; `cuts-r1/` has 8 moment folders each with ≤ 9 OGGs and a `notes.json`; the publish result names the new version | as stated; then STOP for votes |

Commit after each checkpoint on `main`, staged by path (`_tools/sfx_cuts.py _tools/test_sfx_cuts.py _tools/compare_page.py _tools/CONTEXT.md`; then `audio/sfx-harvest-loop/analysis audio/sfx-harvest-loop/cuts-r1 _tools/sfx_recipes.json game/reports/votes/design-votes.html* game/reports/votes/sfx-cuts-r1`). Do not stage the unrelated working-tree changes listed in `git status` (agent-runs, tests, project.godot).

## How to run it

- The lead (main session) reads this whole plan and writes no code in checkpoint 1.
- Checkpoint 1: launch T1, T2 and T3 as subagents in one message. Each brief names its task, its file only, the criteria it serves, the design choices above, the quality bar ([[edit-lines-only]] for T3: change only the needed lines), a reply of at most 150 words with the file changed and its proof command's result, and forbids git.
- Only the lead runs the checks, commits and updates **Progress**. Commits on `main` ([[one-folder-rule]]) through the pre-commit gate, never `--no-verify`.
- Tooling tests run by path with `python -I` ([[no-inline-python]]); no Godot runs are needed (if one becomes needed, it goes to Rex, [[rex-runs-scripts]]).
- Anything unplanned is written into this plan before anyone builds it. Something that broke gets an L-number record in `_meta/learnings/`.
- If the context is half full after a checkpoint, write the next step into **Progress** and stop for a fresh session.
- The ffmpeg install is the designer's (`! winget install ffmpeg` in the prompt); the lead asks for it in AskUserQuestion before checkpoint 2 if `ffmpeg -version` fails.

## Proof

| Criterion | Test | Breaking edit that must make it fail |
|---|---|---|
| 1, 3 | `test_sfx_cuts.py` onset and silence cases | in `onsets`, change the 9 dB rise to 30 dB (clicks missed) |
| 1 | seam case | make `seam` return a suggested end of `len(samples) - 1` regardless of zero crossings |
| 2 | test checks `<stem>.svg` and a `report.md` row exist for each input | skip writing the SVG |
| 4, 5 | render duration cases | drop the `atempo` filter from `ffmpeg_args` (the tempo 1.5 cut comes out 1.5× too long) |
| 6 | `onset:9` case | make `resolve_recipe` clamp a missing onset to the last one instead of stopping |
| 7 | missing-ffmpeg case | make `ffmpeg_path()` return `"ffmpeg"` without checking it exists |
| 8 | T3's byte-identical run plus a run with `--audio-images` that must contain `image/svg+xml` | always emit the `<figure>` even with no images |

Whole build: `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`. At the end, apply each breaking edit, confirm its test fails, then revert it with the exact inverse Edit (never `git checkout` or a reset). Before each commit, read the actual files, not the subagents' reports. Finally use it through the real entry points: the `analyze` and `render` commands of checkpoint 2, and the published Design Votes page plays each cut with its waveform.

## Review (fresh subagent, 2026-12-01)

Applied above: cut SVGs written by `render` (the source-named analysis SVGs never matched the cut cards); rate filter uses the source's rate, trim first; `aloop` needs `size`; patch cuts capped at 8; meadow gets a seam preview, not a 3× loop (1 MB); "other 10"; test fixture expectations, 0-based `onset:N`, −120 dBFS floor; seam on the original's samples; T3b commits the uncommitted round 2-3 vote files before T7 overwrites `design-votes.html.files.json`. Checked fine by the reviewer: vote ids and the `--audio`/`--audio-notes` wiring (`compare_page.py` 474-499, 547-549, 575); `sfxcut-` ids don't clash with `sfx3-`; nothing writes outside the repo.

## Progress

- 2026-12-01, start: ffmpeg 9.1 is installed (winget) but not on this session's PATH (`$LOCALAPPDATA/Microsoft/WinGet/Packages/Gyan.FFmpeg_…/ffmpeg-9.1-full_build/bin/`). Unplanned addition: `ffprobe_path()` = `ffprobe` beside the resolved ffmpeg, else on PATH (`FFPROBE` env var first); checks and runs in this session set `FFMPEG` to the winget path via `env FFMPEG=… python -I …`.
- Checkpoint 1 done (2026-12-01): T1 `sfx_cuts.py` (648 lines; adds a `seam_preview` recipe field and `max_slices`), T2 `test_sfx_cuts.py` (12 tests), T3 `compare_page.py --audio-images`. Lead fix: the script's repo-only output guard rejected the tests' system-temp folders (3 fails); it now also accepts `tempfile.gettempdir()`. Checks: 12/12 with ffmpeg; T3 output byte-identical without the flag; `py_tests` 6/6, `links` 0 broken, `consistency` OK. Breaking edits 1-8 each failed their test, all reverted by inverse Edit. Note on edit 1: a 30 dB rise does not miss the test clicks (they rise from the −120 dB floor), so 300 dB was used. Unrelated working-tree changes from another session (`game/scripts/hint.gd`, `game/tests/*`) left unstaged.
- Checkpoint 2 (2026-12-01): T3b committed (075291a). T4: 18 rows, 18 SVGs in `audio/sfx-harvest-loop/analysis/`. T5 reasoning (helper `_meta/drafts/0.3.4/sfx_inspect.py`, unplanned, read-only over `analysis.json`):
  - **sale_coins:** 21 onsets but 7 drops (each drop splits into 2-3 onsets), so `"slices": "onsets"` would have given fragments and capped to the first 3 drops. Instead 7 explicit cuts: start `onset:N` at each drop's first onset (0, 3, 6, 9, 11, 13, 18), length to the next measured quiet gap + 40 ms.
  - **patch_plant:** densest 2 s windows by onset count: 5.25 s (13 onsets) and 8.5 s (12, first not overlapping); 4 speeds each, 10 ms in / 150 ms out fades (cut mid-dig).
  - **honey_pour:** steadiest 3 s = 8.0 s, spread 8.3 dB (none under the plan's 6 dB); rates 0.85/0.7/0.6.
  - **truck_drive_off:** the level climbs to −8 dB at 18.5 s then drops to −15 dB and holds to the end (the file is cut, not faded), so pull-away = 18.5 s → end (3.65 s), and a second from 17.5 s through the peak (4.65 s); 1.5 s fade-out; 0 and −6 dB.
  - **hint_appear:** head silence measured 0 (nothing to trim); second note decays to −35 dB by 0.5 s, so the short tail = 0.6 s with a 0.2 s fade.
  - **bee_hum:** steadiest 4 s = 10.5 s (6.7 dB spread), 6 s = 9.0 s (7.6 dB). The source section sits at about −42 dBFS, so the plan's −20/−32 dB taken as levels under the one-shots (about −18 dBFS): gains +3 and −9 dB (rendered −40 and −52 dBFS). Fades 50 ms per repetition, so the 3× audition has a small dip at each repeat (audition only).
  - **crank_loop:** 1.22 s file, so a 1 s seam preview plus the whole loop 4× with no fades (the "click" flag is the tick-vs-silence level jump; the sample step is 0.002). **meadow_bed:** 3 s seam preview at the suggested end 83.774 s.
  - T6: 35 cuts in 8 folders, every duration as expected, all under 1 MB; the cuts re-measured (`_meta/drafts/0.3.4/cuts-check/report.md`) all hold sound at the expected levels. T7: Design Votes **version 33**, h1 "Sound cuts, round 1", 8 sections `sfxcut-*`; `game/reports/votes/sfx-cuts-r1/notes.json`. STOP for the designer's votes.
- 2026-12-02, votes read (`game/reports/votes/sfx-cuts-r1/decisions.json`, 35e0483). Designer picked **round 2 cuts** next; coins: all 7 drops used as random variants ("they all pretty much sound the same… I just need variation"). Unplanned addition, written here before building: a cut's `"layers": [{"start", "rate", "gain_db"}]` mixes offset copies of the source under the main cut (`asplit` → per-branch trim/rate/gain → `amix=…:duration=first:normalize=0` → shared tempo, gain, fades, loop), each layer trimmed to `length × its rate ÷ the main rate` so it lasts as long; for the bee hum's "needs more bees, maybe an overlap". Test: the render-durations case gains a layered cut (E). Round 2 recipes: `_tools/sfx_recipes_r2.json` → `cuts-r2/`, sections `sfxcut2-*`.
- 2026-12-02, round 2 votes read (`game/reports/votes/sfx-cuts-r2/decisions.json`): all no (pour "too much like water", 0.4 "better"; hum "loop too easily distinguishable"). Designer picked (AskUserQuestion): hum = long loop with no audible repeat (the longest clean stretch, 5.3-15.7 s, layers from other points; the game starts it at a random point); pour = slower + duller. Unplanned addition, written here before building: a cut's `"lowpass": Hz` (`lowpass=f=Hz` after tempo, before gain); test `test_lowpass_dulls_the_click` (≥ 10 dB off a 1 kHz click at 200 Hz; fails with the filter replaced by `anull`). Round 3: `_tools/sfx_recipes_r3.json` → `cuts-r3/`, sections `sfxcut3-*`.
