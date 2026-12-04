---
name: ab-comparison-page
description: "Every creative A/B choice gets a section on the one local Design Votes page (compare_page.py add, served by votes_server.py); votes read from the mirror files"
metadata:
  node_type: memory
  type: feedback
  originSessionId: e0d1da16-c10b-4153-9084-bbcd654fdb0b
  modified: 2026-12-04T05:59:22.519Z
---

Any creative A/B test (layout, framing, colour or token, look options; any choice with two or more acceptable answers)
gets a screenshot comparison page for the designer. **All of them go into the one local Design Votes page**
(`game/reports/votes/design-votes.html`, local since 2026-12-04): a new question becomes a new section on it, and earlier
rounds stay collapsed. Add a section with `python -I _tools/compare_page.py add game/reports/votes/design-votes.html
game/reports/votes/design-votes.html ...` (shots and audio linked as `/f/<repo path>`; `--inline` keeps the old artifact
output), then serve it with `python -I _tools/votes_server.py [--port 8765]` in the background and give the designer
http://127.0.0.1:8765/ (this machine only). Nothing is published, there is no 16 MB cap, and never a separate artifact
(designer, 2026-11-05: the V3 and Flower Patch pages opened in the browser as two separate artifacts). The old online
artifact (https://claude.ai/artifact/17i3YsGsf9zD7NowGxtDSa) is read-only history. Layout reference: "Zoom Framing Options",
https://claude.ai/artifact/37Prvthj1P2Z2bQPokRkym (brief, one card per option with letter, title, 720 × 1280 shot,
measured numbers with pass/low pills, the current build as the reference). Nothing is applied until the designer picks.
The designer wants real screenshots (not just text/ASCII) and at most 9 images per page (e.g. 3 × 3 settings), each with
yes / maybe / no buttons and a note. Each vote saves as the designer clicks, into
`game/reports/votes/design-votes-db/votes/<id>.json` (a `:` in an id is stored as `%3A`). On "read my votes", read the
mirror files whose names start with the section's prefix and write the round's `decisions.json` next to the shots in the
repo (no ArtifactData). Builder scripts:
`_tools/compare_page.py` (subcommands `page` = option cards, `round`/`votes` = vote grids, `stop` = one designer-stop row of a blackboard; layout in `_tools/compare_page_head.html`).
`_tools/guard_shell.py` refuses publishing any `game/reports/votes/` or `variants/` page as an artifact (vote candidates live in `votes/<vote-id>/<option>/` since 2026-11-21).

**Numerical visual changes too** (designer, 2026-11-07): any visual change that comes down to a number (a scale, an
offset, a margin, a size: e.g. 0.1.4's frame scale 1.35× vs a wider hive, or the anchor offsets) gets its own section on
Design Votes, built with the existing scripts (`ui_shots.py` / `model_shots.py` to render the values, then
`compare_page.py add --versions` or `--option`). "It's hard for me as a human to decide without a visual." Never ask the
designer to pick a visual number from text alone; a question in chat or a blackboard stop links the section.

**Every asset or variation choice, audio included** (designer, 2026-11-30, on Andrew's SFX shortlist): when the designer
marks some picks and leaves others, the moments not picked (rejected, "unsure", gaps) go on Design Votes as a section with
the candidates side by side (audio: a player per candidate, `compare_page.py add --audio`). Same rule for any choice of
assets or variations; never leave the alternates only in a markdown table.

**Contact sheets too small** (designer, 2026-11-07): when a section shows the combined sheet (`contact_sheet.py`, all
shots tiled in one image), it must take more space: full content width, and click-to-enlarge, or the shots shown as
separate cards instead. Fix it in `_tools/compare_page.py` / `compare_page_head.html` before the next votes page.

**Why:** the designer asked for it (2026-11-05), while reviewing the M2 style loop: creative choices are theirs, and
they decide by looking at the options side by side.

**How to apply:** in the M2 style loop it is spec item 5a (`_tools/compare_page.py`, designer stops); outside the loop,
build the page whenever a proposal or a build offers options. Related: [[dev-mode-and-pacing]], [[session-handoff]].
