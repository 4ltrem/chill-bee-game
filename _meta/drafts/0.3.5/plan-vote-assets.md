---
author: orchestrator
type: plan
status: superseded by plan-local-votes.md (designer 12/4: local page)
description: compare_page.py stops inlining shots as base64; images go to the Design Votes artifact's asset store and the page links them, and the live page's 251 inlined images are migrated, so the page drops from 15.8 MB to well under 1 MB (designer 12/4)
---

# Plan: Design Votes images as uploaded assets

## Goal and done

As the designer, I want the Design Votes page to link its shots from the artifact's asset store instead of carrying them inline, so that new vote rounds never hit the host's 16 MB page cap (designer 12/4, quiz: "Upload shots as assets"; the cap itself can't be lifted).

Facts (12/4): live page v44 = 15.79 MB, 621 lines, 151 inlined PNG + 100 inlined SVG (`data:image/...;base64`), 154 audio files already published beside it via `files` (`OUT.files.json`, `compare_page.py:471`). Stored capabilities `{"db":{}}`.

Acceptance criteria:
1. Every `compare_page.py` builder (`page`, `round`, `votes`, `stop`, `variants`, `add` with `--variants`/`--versions`/`--stop`/`--audio-images`) writes `src="asset:<sha12>.<ext>"` placeholders instead of `data:` URIs, and writes `OUT.assets.json` = {placeholder key: source path} for files not yet in the ledger.
2. A ledger `game/reports/votes/design-votes.assets.json` = {sha12.ext: url} records every uploaded file; a file whose sha is already in it is not listed for upload again (same shot = same url).
3. New subcommand `link PAGE OUT --ledger L` replaces every `asset:` placeholder with its ledger url; it exits non-zero and writes nothing if any placeholder has no url, or a url doesn't start with `/_blob/` or `https://`.
4. New subcommand `extract PAGE OUT --dir D` moves each inlined `data:image/(png|svg+xml);base64,...` out of an existing page into `D/<sha12>.<ext>` (decoded bytes), puts a placeholder in its place and lists the new files in `OUT.assets.json`; the page's text is otherwise byte-identical.
5. The live page, migrated (extract, upload, link), is published to the same URL with `capabilities: {db: {}, assets: {}}`, is under 1 MB, shows every earlier shot, and every vote in the `votes` collection still shows on its card.
6. `--help`/docstring, `_tools/CONTEXT.md:19` and `_meta/memory/ab-comparison-page.md` describe the new flow; `links.py` and `consistency.py` pass.

## Read first

- `_tools/compare_page.py:1-35` (docstring, `b64`, `img`), `:133`, `:194`, `:368`, `:387` (img src sites), `:415-426` (`cmd_add`, writes `OUT.files.json`), `:471-493` (`AUDIO_FILES` pattern to copy for `ASSET_FILES`; the waveform SVG at `:484`), `:534-602` (argparse and dispatch).
- `_tools/model_shots.py:30,87-88` imports `compare_page.cmd_variants`: its standalone `vote.html` must still render locally, so `variants`/`page`/`round`/`votes`/`stop` keep inlining by default and only `add` (the Design Votes path) uses placeholders, unless `--inline` is given (decide in task 1; see Pitfalls).
- `_tools/guard_shell.py:120-128`: asset publishes (`asset: true`) to `DESIGN_VOTES` are allowed; nothing to change.
- `game/.gitignore:12`: `design-votes.html` is not committed. The extracted image folder `game/reports/votes/design-votes-assets/` is also gitignored (add a line); the ledger json IS committed.
- `_meta/learnings/L07-design-votes-cards-tied-clicks-to-the.md`: keep the duplicate-id refusal in `cmd_add`.
- Artifact tool contract (the lead's part): upload = `Artifact` publish with `url` = Design Votes, `asset: true`, `file_paths` (at most 25 image/SVG files per call, under the working directory); the result gives each file's `url`. The page must declare `assets`, and a non-empty `capabilities` object is a FULL set: always pass `{db: {}, assets: {}}` or the votes db is revoked. SVG cap 2 MiB (sanitized), images 20 MiB.

## Tasks

Checkpoint 1 (one file, one owner):
- **T1 (general-purpose subagent, `_tools/compare_page.py` only).** (a) `img()`/`b64()` call sites route through one `shot_src(path)`: inline mode returns today's data URI; asset mode returns `asset:<sha12>.<ext>` (sha256 of the bytes, first 12 hex) and records `ASSET_FILES[key] = path` unless the key is in the ledger. Asset mode is on for `add` (flag `--inline` turns it off); the other subcommands stay inline. The waveform SVG (`:484`) goes through the same function. (b) `cmd_add` writes `OUT.assets.json` beside `OUT.files.json` and prints "N new image(s): upload with Artifact asset publish, then `compare_page.py link`". (c) `link` and `extract` subcommands per criteria 3-4; `--ledger` defaults to `game/reports/votes/design-votes.assets.json`. (d) docstring usage lines. Pitfalls: decode base64 exactly (no `\n` left in the match); the regex must stop at the closing quote; keep `add_sections` untouched. Proof command: `python -I _tools/test_compare_page.py` (T2).
- **T2 (same subagent, new file `_tools/test_compare_page.py`, unittest, standard library).** Tests: placeholder written + `assets.json` lists the file (crit. 1); ledger hit not re-listed (2); `link` replaces all, refuses a missing key and a bad url, writes nothing on refusal (3); `extract` round-trip: extracted bytes == decoded original, and re-inlining the placeholders gives back the original page byte for byte (4); model_shots path (`cmd_variants`) still inlines (1).

Checkpoint 2 (lead only: tool calls, no code):
- **T3 migration.** (1) `Artifact read` Design Votes, save the live copy (never the local `design-votes.html`, which went stale 12/4). (2) `compare_page.py extract LIVE game/reports/votes/design-votes.html --dir game/reports/votes/design-votes-assets`. (3) Upload the listed files in batches of 25 (11 calls); after each call append its `{key: url}` pairs to the ledger with Edit; check the count matches. (4) `compare_page.py link`. (5) Check size < 1 MB and zero `data:image` and zero `asset:` left (Grep). (6) Publish with `capabilities: {db: {}, assets: {}}`. (7) `ArtifactData list votes` count unchanged (302 on 12/4) and spot-check three old sections render (Artifact read the page, a shot url resolves).

Checkpoint 3 (general-purpose subagent, docs only):
- **T4.** `_tools/CONTEXT.md:19` row, `_meta/memory/ab-comparison-page.md` (the flow: add → upload `OUT.assets.json` → link → publish with both capabilities; always build on the live copy), `game/.gitignore` line for `design-votes-assets/`.

T1+T2 are one subagent (T2 tests T1's names). T3 waits on checkpoint 1. T4 waits on T3 (it documents what worked).

## Checkpoints

1. `python -I _tools/test_compare_page.py` all pass; `python -I _tools/compare_page.py add --help` shows `--inline`, and `link`/`extract` exist. Commit.
2. Live page published under 1 MB with both capabilities; votes list count unchanged; ledger committed. Commit (ledger + any fix).
3. `python -I _tools/links.py` and `python -I _tools/consistency.py` pass. Commit.

## How to run it

- The lead (main session) reads the whole plan and writes no code; T1/T2 and T4 go to general-purpose subagents (one message per checkpoint), briefed with only their task rows, [[edit-lines-only]], a reply of at most 150 words (files changed + command result), and no git.
- Only the lead runs checks, commits (on `main`, through the pre-commit gate, never `--no-verify`, staged by path) and updates **Progress**.
- Tooling tests the lead runs by path with `python -I`, never inline Python ([[no-inline-python]]).
- Anything unplanned goes into this plan before it is built; a break gets an L-record in `_meta/learnings/`.
- If the context is half full after a checkpoint, write the next one into **Progress** and stop for a fresh session.

## Proof

| Criterion | Test | Breaking edit that must fail it |
|---|---|---|
| 1 | `t_add_writes_placeholder_and_assets_json` | make `shot_src` always return the data URI |
| 2 | `t_ledger_hit_not_relisted` | skip the ledger lookup in `shot_src` |
| 3 | `t_link_refuses_missing_and_bad_url` | change `link`'s missing-key check to `continue` |
| 4 | `t_extract_round_trip` | write the base64 text instead of the decoded bytes |
| 1 (model_shots) | `t_variants_still_inline` | default asset mode on for every subcommand |
| 5 | manual T3 step 5-7 | (live check: zero `data:image`, size, votes count) |

Whole build: `python -I _tools/test_compare_page.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`. At the end apply each breaking edit, confirm the failure, revert with the exact inverse Edit (never git checkout). Check the actual files before each commit, not the reports ([[fix-needs-commit]]). Finally use it for real: the pending round (bee-r1 + preview-auto_sell-r2, `game/reports/variants/<prop>/round-N/`) goes on the page through `add` → upload → `link` → publish.

## Pitfalls

- Capabilities are a full set: publishing `{assets: {}}` alone revokes `db` and every vote button breaks.
- Build on the live copy (Artifact read), never the local html: on 12/4 it was a round behind.
- The lightbox (`LB_JS`) copies `img.src`: works with urls, no change.
- 11 upload calls each need an approval; tell the designer before step 3.

## Progress
