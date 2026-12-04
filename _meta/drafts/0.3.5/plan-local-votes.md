---
author: orchestrator
type: plan
status: draft
description: Design Votes moves off claude.ai to a local page served from the repo by _tools/votes_server.py; shots and audio load by path, votes save straight into game/reports/votes/design-votes-db/votes/; no 16 MB cap, no publish, no uploads (designer 12/4; replaces plan-vote-assets.md)
---

# Plan: a local Design Votes page

## Goal and done

As the designer, I want Design Votes as a local page served from the repo, so that vote rounds never hit the 16 MB artifact cap, need no publish or upload approvals, and my votes land in the repo as I click (designer 12/4 quiz: "Local page", accepting: this machine only, no phone or shared link).

Facts (12/4): live artifact v44 = 15.79 MB (151 inline PNG + 100 inline SVG, base64 via `b64`, `_tools/compare_page.py:24`); 154 audio files published beside it from `design-votes.html.files.json` (`compare_page.py:424`); votes in its db collection `votes` (302 docs); a repo mirror of older votes already exists, `game/reports/votes/design-votes-db/votes/<id>.json` (281 files, same doc shape: `file, note, question, updatedAt, vote`).

Acceptance criteria:
1. `python -I _tools/votes_server.py [--port 8765]` serves on 127.0.0.1 only: `/` = `game/reports/votes/design-votes.html`; `GET /f/<repo-relative path>` serves a file under the repo with an image/audio/html extension only (png, svg, jpg, webp, ogg, mp3, wav), 404 for anything else, `..`, or a path outside the repo; `GET /api/votes` returns every doc in the mirror as `{id: doc}`; `POST /api/votes/<id>` with a JSON body writes `design-votes-db/votes/<id>.json` (id must match the db id charset `[A-Za-z0-9_\-.~:@+]{1,200}`, body under 64 KB, else 400). It prints the URL and runs until stopped.
2. The page script (`compare_page.py:262-291`) gets a local adapter: on `localhost`/`127.0.0.1` it uses `/api/votes` (load once on start, POST on each change) with the same `state`/`paint`/`tally`/status text; on claude.ai the db path is unchanged. Votes and notes survive a reload.
3. `compare_page.py add` (the Design Votes path) writes `src="/f/<repo-relative path>"` for shots, waveform SVGs and audio instead of base64 or published-file paths; `--inline` keeps today's output. Other subcommands (`page`, `round`, `votes`, `stop`, `variants`; `model_shots.py:87` uses `cmd_variants`) keep inlining. The mode is a module-level flag set only in `main()`'s `add` branch (it must switch inside `vote_card`, `compare_page.py:378-391`, which `stop_section`, `variants_section`, `versions_section` and `audio_card` share). MIME/extension comes from the file, not hard-coded PNG (`:484` passes an SVG).
4. `cmd_add` also swaps an old page's vote script for the new one (pages built before this change), the way it already swaps `LB_JS_OLD` (`:409`), so adding to the existing page upgrades it.
5. Migration: the 302 online votes are exported once into the mirror (newer `updatedAt` wins over an existing file); the existing page's audio `src="audio/..."` paths are rewritten to `/f/<source path>` from `design-votes.html.files.json`; old inline images stay inline (no cap locally). The page opens from the server with every section, shot, player and saved vote showing.
6. Rules follow the change: `guard_shell.py:120-128` no longer tells agents to publish to `DESIGN_VOTES` (the message points at `compare_page.py add` + `votes_server.py`; the "never a separate artifact" block stays for `game/reports/votes|variants/` pages); `_meta/memory/ab-comparison-page.md` and `_tools/CONTEXT.md:19` describe the local flow ("read my votes" = read the mirror files for the section's prefix and write the round's `decisions.json`); the online artifact stays as read-only history.

## Read first

- `_tools/compare_page.py:1-35` (docstring, `b64`, `img`), `:58`, `:74`, `:80`, `:133`, `:194`, `:368`, `:387` (every `b64` use), `:220-293` (page script: `paint`, `tally`, `save`, the db block), `:393-426` (`add_sections`, `LB_JS_OLD` swap, `cmd_add`, `AUDIO_FILES` json), `:471-510` (`audio_card`, waveform SVG at `:484`), `:534-602` (argparse, dispatch).
- `_tools/model_shots.py:30,87-88` (imports `cmd_variants`; its local `vote.html` must keep inlining).
- `_tools/guard_shell.py:44` (`DESIGN_VOTES`), `:120-128` (`artifact()` rule); `_tools/test_guard_shell.py` if present (grep it for `Design Votes`).
- `_meta/learnings/L07-design-votes-cards-tied-clicks-to-the.md`: keep the duplicate-id refusal in `cmd_add`.
- Stdlib server pattern: `http.server.ThreadingHTTPServer` + `BaseHTTPRequestHandler`; resolve paths with `Path.resolve()` and check `is_relative_to(ROOT)`.

## Tasks

Checkpoint 1 (parallel, two subagents, no shared file):
- **T1 (general-purpose, new `_tools/votes_server.py` + new `_tools/test_votes_server.py`).** Criterion 1. Tests start the server on a free port in a thread against a temp root (constructor takes `root` and `db_dir`): serves the page; serves an allowed file; 404 for `..`, absolute, outside-root and `.py`; GET/POST round trip writes the file; bad id and oversize body are 400. Proof: `python -I _tools/test_votes_server.py`.
- **T2 (general-purpose, `_tools/compare_page.py` + new `_tools/test_compare_page.py`).** Criteria 2, 3, 4. Add `LINK_MODE` flag + `shot_src(path)` (data URI when off; `/f/<repo-relative>` when on); route every `b64` site through it; audio `src` uses it in link mode; the local db adapter in the page script (same object shape: `collection('votes').doc(id).set(obj)` and `onSnapshot(cb)` where `cb` gets `{docs:[{id, data()}]}`), so `save` and the loader stay as they are; `VOTE_JS_OLD` swap in `add_sections`; `--inline` flag; `--relink-audio FILES_JSON` on `add` (rewrites the page's `src="audio/..."` to `/f/<source path>` from the json map, for T3). Reset module globals (`AUDIO_FILES`, flag) at the start of `main()` so tests don't leak. Tests: link mode writes `/f/` srcs for a shot, an SVG and an audio file; `cmd_variants` still inlines; an old-script page gets the new script after `add`; duplicate ids still refused. Proof: `python -I _tools/test_compare_page.py`.

Checkpoint 2 (lead, after checkpoint 1):
- **T3 migration (lead, tool calls).** (1) `ArtifactData list votes` with `out_dir` to scratchpad; copy each doc into `design-votes-db/votes/` where it is new or newer (a one-off script in `_meta/drafts/0.3.5/`, run by path, never inline Python). (2) `Artifact read` the live page (the local html was a round behind on 12/4), save it as `game/reports/votes/design-votes.html`. (3) Run `compare_page.py add` once with the pending round (bee-r1, preview-auto_sell-r2) so the script swap and audio path rewrite happen (audio rewrite: a `--relink-audio FILES_JSON` option on `add`, built in T2; add it to T2's rows if missing). (4) Start `votes_server.py` with Bash `run_in_background`; the designer opens the printed URL and checks: one old shot, one audio player, one old saved vote, a new vote saved (file appears in the mirror).

Checkpoint 3 (general-purpose subagent, rules and docs):
- **T4.** Criterion 6: `guard_shell.py` message, `_meta/memory/ab-comparison-page.md`, `_tools/CONTEXT.md` row for `votes_server.py` and the `compare_page.py` row, `.claude/skills/*` or agent files that say "publish to Design Votes" (grep `17i3YsGsf9zD7NowGxtDSa` and `Design Votes`), and the handoff line. Proof: `python -I _tools/test_guard_shell.py` (if present), `python -I _tools/links.py`, `python -I _tools/consistency.py`.

## Checkpoints

1. Both test files pass. Commit.
2. Votes exported (mirror count >= 302), page served, designer's four checks pass. Commit the mirror and any fix.
3. Grep finds no instruction to publish votes to the artifact; links and consistency pass. Commit.

## How to run it

- The lead (main session) reads the whole plan and writes no code; T1, T2 (one message, parallel) and T4 go to general-purpose subagents briefed with only their task rows, [[edit-lines-only]], at most 150 words back (files changed + command result), no git.
- Only the lead runs checks, commits (on `main`, pre-commit gate, never `--no-verify`, staged by path) and updates **Progress**. Tooling tests run by path with `python -I`.
- The server runs in the background (Bash `run_in_background`), never a foreground sleep; stop it when the session ends.
- Anything unplanned goes into this plan first; a break gets an L-record.
- Half-full context after a checkpoint: write the next one into **Progress** and stop.

## Proof

| Criterion | Test | Breaking edit that must fail it |
|---|---|---|
| 1 path safety | `t_outside_root_404` | drop the `is_relative_to` check |
| 1 write | `t_post_writes_mirror_file` | write to a temp name only |
| 1 bad id | `t_bad_id_400` | remove the id regex check |
| 2/3 link mode | `t_add_writes_f_srcs` | make `shot_src` always return the data URI |
| 3 inline kept | `t_variants_still_inline` | turn link mode on at import |
| 4 script swap | `t_add_upgrades_old_vote_script` | skip the `VOTE_JS_OLD` replace |
| 5 | designer's four checks (T3 step 4) | - |

Whole build: both test files, `python -I _tools/links.py`, `python -I _tools/consistency.py`. Apply each breaking edit, confirm the failure, revert with the exact inverse Edit. Check the actual files before each commit ([[fix-needs-commit]]). Last: the real use: the bee-r1 + auto_sell-r2 round voted on the local page, then "read my votes" from the mirror.

## Pitfalls

- Bind 127.0.0.1, never 0.0.0.0. Only listed extensions; no directory listings.
- Windows paths: build `/f/` urls with forward slashes from `Path.relative_to(ROOT).as_posix()`.
- The page is ~16 MB: serve it with `Content-Length`; that's fine locally.
- Ids with `:` (e.g. `spin-r1-A-farm:-88-px-today`): the mirror file name uses `%3A` (Windows; a raw `:` makes an NTFS alternate stream). Server encodes on write, decodes on list (`t_colon_id_round_trip`); the export already uses `%3A`.
- `onSnapshot` locally is a one-time load (no live updates across tabs); say so in the status line.

## Progress

- 12/4: Checkpoint 1 done. `test_votes_server.py` 13/13, `test_compare_page.py` 6/6, links and consistency pass. All 6 proof edits failed their tests and were reverted. `t_outside_root_404` at first passed without `is_relative_to` (the `..` pre-check caught it first and symlinks are unavailable), so it now uses a `mklink /J` junction.
- 12/4: T3 step 3 prep: the json only held the last `add`, so `build_audio_map.py` builds `audio-map-full.json` from every git version plus the sfx2 rule (`audio/sfx2-<m>/` → `audio/sfx-harvest-loop/vote-r2/<m>/`): 154/154 mapped, every file exists.
- 12/4: T3 step 3 done: `add` with bee-r1 (prefix `upgrade-previews-bee`) and auto_sell-r2 (`upgrade-previews-autosell`) + `--relink-audio audio-map-full.json`. The page now has 0 `audio/` srcs, 159 `/f/` srcs and the local script. Step 4: server running (background); curl: page 200, ogg 200, `.py` 404, `/api/votes` 302 docs with `:` ids decoded. Designer: all four checks pass (12/4). Mirror 307 = 302 + 5 new round votes saved through `/api/votes`. Checkpoint 2 committed; next T4.
- 12/4: Checkpoint 3 done. The guard refuses any artifact publish of a votes/variants page; its tests live in `test_generate.py` (107 OK). Memory, CONTEXT, docstrings and the handoff are updated; links and consistency pass; the old link survives only in history. T4's edits to `MEMORY.md` and `rex-runs-scripts.md` are left unstaged: those files also hold earlier, uncommitted memory work. Plan complete; last step: "read my votes" from the mirror.
- 12/4: T3 step 1 done early: 302 docs exported, `merge_votes.py` added 21 new, 0 overwritten, mirror = 302. Step 2: live v44 read (15,791,347 B); the local page = live + one 86 B `.lb.full` lightbox CSS rule, so the local file is kept (not overwritten).
