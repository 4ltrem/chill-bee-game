---
id: L74
title: "L74 · 0.4 C13, C7, C9: agents hand-edited journal.csv instead of content/ui-labels.md, three goal stops"
description: "Labels hand-added to journal.csv stopped three goals"
date: 2026-12-12
cause: "Agents working outside their brief"
noticed: check
prevention: code
status: "Code: label_check.py as a goal_agent step check with a labels fix-round rule; content/ui-labels.md in BUILD_PATHS, checkpoint.py DEFAULT_PATHS and Patricia's SCOPE; tests test_patricia_may_edit_the_labels_and_translations and test_label_check.py"
---

# L74 · 2026-12-12 · 0.4 C13, C7, C9: agents hand-edited journal.csv instead of content/ui-labels.md, three goal stops

- **What broke:** C13, C7 and C9 stopped on `t_journal_csv_equals_script_output`; C12 added 6 duplicate keys; the C13 `--accept` checkpoint left `content/ui-labels.md` uncommitted.
- **How noticed:** the byte-compare test went red in the goal rounds (`game/reports/goal/0.4/blackboard.md`).
- **Cause:** the spec's main-session step (labels into `content/ui-labels.md` before the run) was skipped, Patricia's scope did not include `content/`, so agents edited the generated `game/translations/journal.csv`; `BUILD_PATHS` had no `content/ui-labels.md`.
- **How fixed:** the main session moved each key into `content/ui-labels.md` and regenerated with `journal_csv.py` (12/12).
- **Prevention:** `_tools/label_check.py` runs as a goal_agent step check; a `labels` FAIL briefs "add the row to `content/ui-labels.md`, run `journal_csv.py`, never edit `journal.csv`"; the file is in `BUILD_PATHS`, `checkpoint.py` `DEFAULT_PATHS` and Patricia's `SCOPE`; `game/CONTEXT.md` spec checklist (df514d1).
