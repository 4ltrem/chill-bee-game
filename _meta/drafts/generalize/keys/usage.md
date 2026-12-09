# Config keys: usage and context group

Merge `usage.json` into `core/_tools/project.json` (and DEFAULTS). Already in project.py and used as is: `context.window`, `context.warn_at`, `paths.usage`, `paths.runlog_csv`, `paths.runlog_md`, `paths.handoff`, `project.owner`.

- `runlog.subagent_table`: table name log_subagent writes ("Subagent runs").
- `runlog.orchestrator_table`: table name log_session writes and runlog.calibrate reads ("Orchestrator").
- `runlog.phase`: free text in the `phase` column of every hook row ("" = blank).
- `runlog.agent_defs`: folder of agent definitions; a `description: Name, ...` line gives the display name in the log ("Name (role)"). Claude adapter only.
- `budget.caps.five_hour`: deny a launch when 5-hour usage + the role's average cost exceeds this %.
- `budget.caps.warn`: allow but warn at this 5-hour %.
- `budget.caps.week`: deny every launch at or above this weekly %.
- `budget.caps.week_slack`: points the weekly % may run ahead of an even pace before heavy roles are denied (`--pace off|on|N` overrides at run time).
- `budget.max_age_minutes`: a reading older than this is ignored (launch allowed).
- `budget.heavy_at`: cost % at which a role counts as heavy for the pace check.
- `budget.unknown_cost`: assumed cost % for a role with no table entry or logged run.
- `budget.week_reset`: ISO time of any past or future weekly reset, rolled by 7 days; used when the reading has none. Empty = no pace check without a reading's `week_resets`.
- `budget.costs`: role id to starting 5-hour cost %, merged over the built-in table (qa-verifier 30, maker 20, general-purpose 10, researcher 3, critic 3, doc-auditor 2, hiring-manager 2, compliance-critic 5, script-runner 3, Explore 3, web-fetch 2, workflow 40). Logged runs replace it with their average.
- `budget.role_map`: Claude `subagent_type` to neutral role id (for the cost lookup).
