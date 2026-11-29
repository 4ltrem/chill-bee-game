---
id: L13
title: "L13 · A repeated step label overwrote kept transcripts"
description: "A repeated label overwrote kept transcripts"
date: 2026-11-08
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: unique names"
---

# L13 · 2026-11-08 · A repeated step label overwrote kept transcripts

- **What broke:** the 15:25 transcripts for "T14.4, T14.5, T.3 fix 1/2/3" (Bob, Patricia) were replaced by the 16:46 step's, so the two runs couldn't be compared.
- **How noticed:** comparing transcripts for L14.
- **Cause:** `keep_transcript` named files only by label, and labels repeat when a goal is retried in the same run.
- **How fixed:** a taken name gets `-2`, `-3`.
- **Prevention:** `test_generate.test_a_repeated_label_never_overwrites_a_kept_transcript`.
