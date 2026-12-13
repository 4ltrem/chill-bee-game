---
name: resume-after-limit
description: "Before a 5-hour limit stops a job, schedule a one-shot CronCreate resume a few minutes after five_resets"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 4bed7a21-54e3-4f95-a5bf-7fcc745a817c
  modified: 2026-12-13T07:32:46.073Z
---

The designer wants work to resume on its own after the 5-hour usage limit resets (2026-12-13).

How: `_tools/statusline.py` now saves `five_resets` (UTC) in `_meta/usage/readings.jsonl`. Read the newest one, convert to local (Toronto) time, and schedule a one-shot `CronCreate` (recurring false) ~3 min after it, with a prompt to read [[session-handoff]] and continue the in-progress job from its last finished step, starting nothing new if none was running.

**Why:** a limit hit mid-job otherwise leaves the session idle until the designer comes back.

**How to apply:** when the 5-hour reading passes ~80% during a job, or the designer leaves for a while, keep the handoff current and schedule the resume. Cron jobs are session-only: they die if Claude Code exits, so the window must stay open. Re-schedule after each reset if the job continues. Related: [[usage-calibration]], [[cost-rules]].
