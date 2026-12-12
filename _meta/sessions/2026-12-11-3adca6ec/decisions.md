---
session: 3adca6ec-1e33-4f32-a050-cea4d44bdf01
dates: 2026-12-11 to 2026-12-11
transcript: session.jsonl (this folder, gitignored)
description: pull fix, 0.3.5 rebuild, two post-final bugs from the itch build logged and diagnosed, wrap-up before the team plan ends
---
# Decisions: session 3adca6ec (2026-12-11 to 2026-12-11)

Paths are from the repository root. "Designer" is the user. Decisions about a single proposal or draft live in that file's `decided:` / `decision:` frontmatter (the ledger); this log holds the process and architecture decisions that have no file of their own.

Format (parsed by `_tools/decision_page.py`): one `### D<n> · <YYYY-MM-DD> · <Topic> · <Title>` heading per decision, then `- Label: text` bullets (`Decided`, `Why`, `Rejected`, `Files`, or any other label); `## Still open` lists what the designer still has to decide.

## Decisions

### D345 · 2026-12-11 · Game build · Two post-final 0.3.5 bugs: diagnose only, no fix yet
- Decided: the designer's feedback on the itch build went into the play-test notes as rows 19 and 20. Row 19: no sound at all on iOS Safari. Row 20: at 5x speed the Spin icon disappears and the comb pile stops loading into the bucket, so the pile grows past the screen edge. The designer chose a diagnosis only. Row 19 is likely Godot 4.2.1's web audio (Godot 4.3 adds a fix), so it waits for the Godot upgrade. Row 20 is a stuck centrifuge state, not the pile's height: Spin shows only when the bucket is FULL (`game/scripts/main.gd:324`), and the pile loads only on `bottling_done` (`main.gd:379`). It is not reproduced yet.
- Why: the course final has shipped; these are fixes for after the final.
- Files: `_meta/drafts/0.3.5/playtest-notes.md` rows 19-20

### D346 · 2026-12-11 · Records & deliverables · Wrap up before the team plan ends
- Decided: the team plan ends at midnight on 12/11, so the designer chose to run end of day at 21:45 instead of attempting the 5x fix. The 0.3.5 builds were rebuilt from code identical to tag 0.3.5 (`f66bcaf`). Their line-ending-only changes to `.import` files were discarded.
- Rejected: trying the 5x repro and fix with a 23:15 hard stop; committing without the routine.
- Files: `_meta/memory/session-handoff.md`

## Still open

- Resubmit the demo link if not done yet (designer).
- Row 20 (5x stuck centrifuge): Quinn writes a 5x repro test that logs centrifuge state, lid_open and pile.cells over several spins; then Patricia fixes it.
- Row 19 (iOS no sound): fix with the Godot upgrade, or a JavaScript audio unlock in the web export's head_include.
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
- Godot 4.7.2 upgrade after the final (also the likely iOS sound fix).
