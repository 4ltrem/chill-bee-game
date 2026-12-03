---
id: L68
title: "L68 · /status showed 0.1.4 waiting on the designer 3½ weeks after it shipped"
description: "Hand-finished goal runs left their boards open; status showed stale stops"
date: 2026-12-02
cause: "Process and the human loop"
noticed: designer
prevention: open
status: "Open: nothing closes a board when a run is finished by hand; 0.1.4 closed by hand (bf505c9), status.py now shows the newest stop"
---

# L68 · 2026-12-02 · /status showed 0.1.4 waiting on the designer 3½ weeks after it shipped

- **What broke:** `/next` printed `0.1.4: waiting-designer (2 fix rounds failed on C2 ...)`. 0.1.4 was finished by hand and merged into `main` on 2026-11-08 at unit 178/178 (`6e22681`, `GOAL_AGENT.md:72`). Two things were wrong. The board's `result:` was never changed after the hand finish. And `_tools/status.py` showed the first of the board's 8 "Waiting for the designer" sections (C2), not the newest one (T14.4, item 14's hive-lid alignment).
- **How noticed:** the designer asked "what's with the waiting designer for 0.1.4?" during `/next`. This is the same kind of problem as docs left untrue by a day's changes, which is the reason Doris and the end-of-day check exist.
- **Cause:** `goal_agent.py` writes `result:` only when it runs. A run finished outside it (by hand, in a `/goal` session, or closed by the designer) keeps its last value. Only 0.3.1 was closed (`result: closed-by-designer` plus a note), and that was done by hand. `status.py:64` used `re.search`, which returns the first match, while the board adds a new section at every stop.
- **How fixed:** the 0.1.4 board was set to `closed-by-designer` with a dated note. `status.py` now takes the last section, and `test_generate.py`'s status test has two sections with the newest one expected (bf505c9). 0.3.2 had the same gap: L63 says the designer closed it by hand, but its board still read `result: waiting-tests`. Its board was closed the same way.
- **Prevention:** open. Ideas: a `goal_agent.py --close --note "..."` command that writes `closed-by-designer` and the note, and a check (status or end-of-day) that flags any open board whose spec has a later version already shipped or tagged.
